package com.isaac.salamanca_bus

import android.annotation.TargetApi
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.drawable.Icon
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.text.SimpleDateFormat
import java.time.OffsetDateTime
import java.util.Collections
import java.util.Date
import java.util.Locale
import java.util.concurrent.Executors
import kotlin.math.roundToInt

/**
 * Keeps buses the user chose to follow in the notification tray, with their
 * arrival time and distance to the stop, updated every 15 seconds.
 *
 * On Android 16 the notifications are Live Updates: a chip in the status bar,
 * pinned at the top of the shade and shown on the lock screen.
 *
 * Runs as a foreground service so updates continue while the app is closed.
 * Needs Android 8 (API 26) or later.
 */
@TargetApi(Build.VERSION_CODES.O)
class BusFollowService : Service() {

    companion object {
        const val ACTION_FOLLOW = "com.isaac.salamanca_bus.FOLLOW"
        const val ACTION_UNFOLLOW = "com.isaac.salamanca_bus.UNFOLLOW"
        const val EXTRA_KEY = "key"
        const val EXTRA_STOP_REF = "stopRef"
        const val EXTRA_STOP_NAME = "stopName"
        const val EXTRA_LINE_REF = "lineRef"
        const val EXTRA_DESTINATION = "destination"
        const val EXTRA_VEHICLE_ID = "vehicleId"
        const val EXTRA_EXPECTED = "expected"
        const val EXTRA_DISTANCE = "distance"
        const val EXTRA_COLOR = "color"

        private const val CHANNEL = "followed_buses"

        /**
         * Tag of the "has reached" / "lost track" notification. Separate from
         * the live one so the system's removal of that one when the service
         * stops can't take the final one with it.
         */
        private const val FINAL_TAG = "ended"
        private const val POLL_MS = 15_000L

        /** Gives up on a bus that hasn't arrived after this long. */
        private const val MAX_FOLLOW_MS = 2 * 60 * 60 * 1000L

        /** Polls in a row without the bus before it counts as lost. */
        private const val MAX_MISSES = 4

        /**
         * Notification texts in the app's language, sent by the app with each
         * follow request (see follow.dart); "§1", "§2" mark the values.
         */
        @Volatile
        var labels: Map<String, String> = emptyMap()

        /** Keys ("stop|vehicle") of the buses being followed, for the app. */
        val followed: MutableSet<String> = Collections.synchronizedSet(LinkedHashSet())

        /** Called on the main thread whenever [followed] changes. */
        var onChange: (() -> Unit)? = null

        fun keyOf(stopRef: String, vehicleId: String) = "$stopRef|$vehicleId"
    }

    private class Follow(
        val key: String,
        val stopRef: String,
        val stopName: String,
        val lineRef: String,
        val destination: String,
        val vehicleId: String,
        val color: Int,
        var expected: Long,
        var distance: Int?,
    ) {
        /** Notification id; never 0, which startForeground rejects. */
        val id = (key.hashCode() and 0x7fffffff).coerceAtLeast(1)
        val started = System.currentTimeMillis()

        /** Distance when following began (or the largest since), for progress. */
        var startDistance = distance
        var updated = started
        var misses = 0
    }

    private sealed interface Result {
        data class Found(val expected: Long, val distance: Int?, val destination: String = "") : Result
        object Missing : Result
        object Failed : Result
    }

    private val main = Handler(Looper.getMainLooper())
    private val network = Executors.newSingleThreadExecutor()

    /** Only touched on the main thread. */
    private val follows = LinkedHashMap<String, Follow>()
    private var foregroundId = 0
    private var fetching = false
    private var destroyed = false
    private val poll = Runnable { pollNow() }

    private val notifications get() = getSystemService(NotificationManager::class.java)

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        notifications.createNotificationChannel(
            NotificationChannel(CHANNEL, text("channel", "Followed buses"), NotificationManager.IMPORTANCE_DEFAULT).apply {
                description = text("channelDesc", "Arrival time and distance of the buses you follow")
                setSound(null, null)
                enableVibration(false)
                setShowBadge(false)
            }
        )
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_FOLLOW -> follow(intent)
            ACTION_UNFOLLOW -> intent.getStringExtra(EXTRA_KEY)?.let { unfollow(it) }
        }
        if (follows.isEmpty()) stopSelf()
        return START_NOT_STICKY
    }

    private fun follow(intent: Intent) {
        val stopRef = intent.getStringExtra(EXTRA_STOP_REF) ?: return
        val vehicleId = intent.getStringExtra(EXTRA_VEHICLE_ID) ?: return
        val key = keyOf(stopRef, vehicleId)
        val distance = intent.getIntExtra(EXTRA_DISTANCE, -1)
        val follow = Follow(
            key = key,
            stopRef = stopRef,
            stopName = intent.getStringExtra(EXTRA_STOP_NAME) ?: stopRef,
            lineRef = intent.getStringExtra(EXTRA_LINE_REF) ?: "",
            destination = intent.getStringExtra(EXTRA_DESTINATION) ?: "",
            vehicleId = vehicleId,
            color = intent.getIntExtra(EXTRA_COLOR, 0xFF1565C0.toInt()),
            expected = intent.getLongExtra(EXTRA_EXPECTED, System.currentTimeMillis()),
            distance = distance.takeIf { it >= 0 },
        )
        follows[key] = follow
        // Following the same bus again clears how it ended last time.
        notifications.cancel(FINAL_TAG, follow.id)
        // Must be foreground within seconds of startForegroundService.
        render()
        changed()
        // A fetch in progress schedules the next one when it's done.
        if (!fetching) schedulePoll()
    }

    private fun schedulePoll() {
        main.removeCallbacks(poll)
        main.postDelayed(poll, POLL_MS)
    }

    private fun unfollow(key: String) {
        val f = follows.remove(key) ?: return
        render()
        notifications.cancel(f.id)
        changed()
    }

    /** Fetches every followed bus off the main thread, then applies the results. */
    private fun pollNow() {
        val snapshot = follows.values.toList()
        if (snapshot.isEmpty() || fetching) return
        fetching = true
        network.execute {
            // One request per stop and line, shared by buses on both.
            val arrivals = snapshot.map { it.stopRef to it.lineRef }.distinct()
                .associateWith { (stop, line) -> fetchArrivals(stop, line) }
            val results = snapshot.associate { f ->
                val list = arrivals[f.stopRef to f.lineRef]
                f.key to when {
                    list == null -> Result.Failed
                    else -> pick(list[f.vehicleId], f.destination) ?: Result.Missing
                }
            }
            main.post {
                fetching = false
                if (destroyed) return@post
                apply(results)
                if (follows.isNotEmpty()) schedulePoll()
            }
        }
    }

    private fun apply(results: Map<String, Result>) {
        val now = System.currentTimeMillis()
        val ended = mutableListOf<Pair<Follow, Notification>>()
        for ((key, result) in results) {
            val f = follows[key] ?: continue // unfollowed meanwhile
            when (result) {
                is Result.Found -> {
                    f.expected = result.expected
                    f.distance = result.distance
                    if (result.distance != null && result.distance > (f.startDistance ?: 0)) {
                        f.startDistance = result.distance
                    }
                    f.updated = now
                    f.misses = 0
                }
                Result.Missing -> {
                    f.misses++
                    // Gone from the stop's list: it arrived if it was about to.
                    val wasClose = f.expected - now < 2 * 60_000 || (f.distance ?: Int.MAX_VALUE) <= 200
                    if (wasClose) {
                        ended += f to finalNotification(
                            f,
                            text("reached", "Bus §1 has reached §2", f.lineRef, f.stopName),
                            text("headingTo", "Heading to §1", f.destination),
                        )
                    } else if (f.misses >= MAX_MISSES) {
                        ended += f to finalNotification(
                            f,
                            text("lost", "Lost track of bus §1", f.lineRef),
                            text("lostText", "It's no longer listed for §1", f.stopName),
                        )
                    }
                }
                Result.Failed -> {} // keep the last data; it shows how old it is
            }
            if (now - f.started > MAX_FOLLOW_MS && ended.none { it.first === f }) {
                ended += f to finalNotification(
                    f,
                    text("tooLong", "Stopped following bus §1", f.lineRef),
                    text("tooLongText", "Followed for 2 hours"),
                )
            }
        }
        for ((f, _) in ended) follows.remove(f.key)
        render()
        for ((f, n) in ended) notifications.notify(FINAL_TAG, f.id, n)
        if (ended.isNotEmpty()) changed()
    }

    /** Shows every followed bus; stops the service when none is left. */
    private fun render() {
        val active = follows.values.toList()
        if (active.isEmpty()) {
            stopForeground(STOP_FOREGROUND_REMOVE)
            foregroundId = 0
            main.removeCallbacks(poll)
            stopSelf()
            return
        }
        val fg = active.firstOrNull { it.id == foregroundId } ?: active.first()
        if (fg.id != foregroundId) {
            foregroundId = fg.id
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(fg.id, build(fg), ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC)
            } else {
                startForeground(fg.id, build(fg))
            }
        }
        for (f in active) notifications.notify(f.id, build(f))
    }

    private fun changed() {
        followed.clear()
        followed.addAll(follows.keys)
        onChange?.invoke()
    }

    /** Android 15 limits data-sync services to 6 hours a day. */
    override fun onTimeout(startId: Int, fgsType: Int) {
        follows.clear()
        render()
        changed()
    }

    override fun onDestroy() {
        destroyed = true
        main.removeCallbacks(poll)
        network.shutdownNow()
        if (follows.isNotEmpty()) {
            follows.clear()
            changed()
        }
        super.onDestroy()
    }

    // ---- Notifications ----

    private fun build(f: Follow): Notification {
        val now = System.currentTimeMillis()
        val seconds = (f.expected - now) / 1000
        val minutes = (seconds / 60.0).roundToInt()
        val atStop = (f.distance ?: Int.MAX_VALUE) <= 30
        val eta = when {
            atStop -> text("atStop", "At the stop")
            seconds <= 30 -> text("arriving", "Arriving")
            minutes >= 60 -> text("atTime", "at §1", clock(f.expected))
            else -> text("inMin", "in §1 min", minutes)
        }
        // The status bar chip shows text of up to 7 characters in full.
        val chip = when {
            atStop || seconds <= 30 -> text("chipNow", "Now")
            minutes >= 60 -> clock(f.expected)
            else -> text("chipMin", "§1 min", minutes)
        }
        val details = listOfNotNull(
            f.distance?.takeUnless { atStop }?.let { text("away", "§1 away", distance(it)) },
            text("due", "due §1", clock(f.expected)),
            f.stopName,
            if (now - f.updated > 60_000) text("noUpdate", "no update since §1", clock(f.updated)) else null,
        ).joinToString(" · ")

        val builder = Notification.Builder(this, CHANNEL)
            .setSmallIcon(R.drawable.ic_stat_bus)
            .setColor(f.color)
            .setContentTitle("${f.lineRef} → ${f.destination} · $eta")
            .setContentText(details)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .setCategory(Notification.CATEGORY_PROGRESS)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            // A group of its own: otherwise Android bundles several followed
            // buses into one collapsed card, hiding their progress.
            .setGroup(f.key)
            .setContentIntent(openStop(f))
            // Dismissed by the user (allowed for Live Updates): stop following.
            .setDeleteIntent(unfollowIntent(f))
            .addAction(Notification.Action.Builder(null, text("stopFollowing", "Stop following"), unfollowIntent(f)).build())
        // Live Update (Android 16): promoted, with the chip text. Older
        // versions ignore these extras.
        builder.addExtras(android.os.Bundle().apply {
            putBoolean("android.requestPromotedOngoing", true)
            putString("android.shortCriticalText", chip)
        })

        val start = f.startDistance
        val current = f.distance
        if (start != null && current != null && start > 0) {
            val progress = (start - current).coerceIn(0, start)
            if (Build.VERSION.SDK_INT >= 36) {
                try {
                    builder.setStyle(progressStyle(f, start, progress))
                } catch (e: RuntimeException) {
                    builder.setProgress(start, progress, false)
                }
            } else {
                builder.setProgress(start, progress, false)
            }
        }
        return builder.build()
    }

    /** The bus moving along a bar in its line's colour towards the stop. */
    @TargetApi(36)
    private fun progressStyle(f: Follow, max: Int, progress: Int) =
        Notification.ProgressStyle()
            .setStyledByProgress(true)
            .setProgressSegments(listOf(Notification.ProgressStyle.Segment(max).setColor(f.color)))
            .setProgress(progress)
            .setProgressTrackerIcon(Icon.createWithResource(this, R.drawable.ic_stat_bus).setTint(f.color))
            .setProgressEndIcon(Icon.createWithResource(this, R.drawable.ic_stop_pin).setTint(f.color))

    private fun finalNotification(f: Follow, title: String, text: String): Notification =
        Notification.Builder(this, CHANNEL)
            .setSmallIcon(R.drawable.ic_stat_bus)
            .setColor(f.color)
            .setContentTitle(title)
            .setContentText(text)
            .setAutoCancel(true)
            .setTimeoutAfter(10 * 60_000L)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(openStop(f))
            .build()

    private fun openStop(f: Follow): PendingIntent = PendingIntent.getActivity(
        this,
        f.id,
        Intent(this, MainActivity::class.java)
            // Reuses the open app (singleTop) or starts it.
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            .putExtra(MainActivity.EXTRA_OPEN_STOP, f.stopRef),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    private fun unfollowIntent(f: Follow): PendingIntent = PendingIntent.getService(
        this,
        f.id,
        Intent(this, BusFollowService::class.java).setAction(ACTION_UNFOLLOW).putExtra(EXTRA_KEY, f.key),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    /** [labels]' text for [key] (or [english]), with §1, §2… replaced by [args]. */
    private fun text(key: String, english: String, vararg args: Any): String {
        var s = labels[key] ?: english
        args.forEachIndexed { i, value -> s = s.replace("§${i + 1}", value.toString()) }
        return s
    }

    private fun clock(ms: Long) = SimpleDateFormat("HH:mm", Locale.getDefault()).format(Date(ms))

    private fun distance(m: Int) =
        if (m < 1000) "$m m" else String.format(Locale.US, "%.1f km", m / 1000.0)

    // ---- Network ----

    /**
     * Upcoming buses at [stop] on [line] by vehicle id, or null when the
     * request failed.
     */
    private fun fetchArrivals(stop: String, line: String): Map<String, List<Result.Found>>? = try {
        val url = URL("https://salamancadetransportes.com/api/siri/arrivals?stop=$stop&line=$line")
        val conn = (url.openConnection() as HttpURLConnection).apply {
            connectTimeout = 10_000
            readTimeout = 10_000
            setRequestProperty("Accept", "application/json")
            setRequestProperty("User-Agent", "SalamancaBus/1.0")
        }
        try {
            if (conn.responseCode != 200) {
                null
            } else {
                val body = conn.inputStream.bufferedReader(Charsets.UTF_8).use { it.readText() }
                parseArrivals(body)
            }
        } finally {
            conn.disconnect()
        }
    } catch (e: Exception) {
        null
    }

    /** Each listed bus's entries (a bus can be listed twice, see [pick]). */
    private fun parseArrivals(body: String): Map<String, List<Result.Found>> {
        val data = JSONObject(body).optJSONArray("data") ?: return emptyMap()
        val out = HashMap<String, MutableList<Result.Found>>()
        for (i in 0 until data.length()) {
            val a = data.optJSONObject(i) ?: continue
            val vehicle = a.optString("vehicleId").takeIf { it.isNotEmpty() } ?: continue
            val expected = try {
                OffsetDateTime.parse(a.optString("expectedArrival")).toInstant().toEpochMilli()
            } catch (e: Exception) {
                continue
            }
            out.getOrPut(vehicle) { mutableListOf() } +=
                Result.Found(expected, parseDistance(a.optString("distance")), destinationOf(a.optString("directionName")))
        }
        return out
    }

    /**
     * The entry for the bus being followed. At a terminus the same bus is
     * listed arriving and then leaving the other way, so match its
     * destination; otherwise take the soonest.
     */
    private fun pick(entries: List<Result.Found>?, destination: String): Result.Found? {
        if (entries.isNullOrEmpty()) return null
        val sameWay = entries.filter { it.destination.equals(destination, ignoreCase = true) }
        return (sameWay.ifEmpty { entries }).minByOrNull { it.expected }
    }

    /** "Puente Ladrillo", or "Cementerio (295) > Puente Ladrillo (309)" as the API used to say. */
    private fun destinationOf(directionName: String) =
        directionName.substringAfterLast('>').trim().replace(Regex("""\s*\(\d+\)\s*$"""), "")

    /** Metres from "1033" (the API since late 2026), "1367 m" or "1,4 km". */
    private fun parseDistance(text: String): Int? {
        val m = Regex("""^\s*([\d.,]+)\s*(km|m)?\s*$""", RegexOption.IGNORE_CASE).find(text) ?: return null
        val value = m.groupValues[1].replace(',', '.').toDoubleOrNull() ?: return null
        return (if (m.groupValues[2].equals("km", ignoreCase = true)) value * 1000 else value).roundToInt()
    }
}

/** Starts following a bus; see [BusFollowService]. */
@TargetApi(Build.VERSION_CODES.O)
fun Context.followBus(args: Map<String, Any?>) {
    val intent = Intent(this, BusFollowService::class.java).setAction(BusFollowService.ACTION_FOLLOW)
    for ((key, value) in args) {
        when (value) {
            is String -> intent.putExtra(key, value)
            is Int -> intent.putExtra(key, value)
            is Long -> intent.putExtra(key, value)
        }
    }
    // Flutter sends small integers as Int; the arrival time must be a Long.
    (args[BusFollowService.EXTRA_EXPECTED] as? Number)?.let { intent.putExtra(BusFollowService.EXTRA_EXPECTED, it.toLong()) }
    (args[BusFollowService.EXTRA_DISTANCE] as? Number)?.let { intent.putExtra(BusFollowService.EXTRA_DISTANCE, it.toInt()) }
    (args[BusFollowService.EXTRA_COLOR] as? Number)?.let { intent.putExtra(BusFollowService.EXTRA_COLOR, it.toInt()) }
    startForegroundService(intent)
}

/** Stops following the bus with [key] ("stop|vehicle"). */
fun Context.unfollowBus(key: String) {
    if (!BusFollowService.followed.contains(key)) return
    startService(Intent(this, BusFollowService::class.java).setAction(BusFollowService.ACTION_UNFOLLOW).putExtra(BusFollowService.EXTRA_KEY, key))
}
