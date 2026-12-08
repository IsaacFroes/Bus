package com.isaac.salamanca_bus

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.math.roundToInt

/**
 * Home screen widget with the next buses at the user's favorite stops, like
 * the app's Favorites tab: per stop, each line and destination with its next
 * bus and the one after. Tapping a stop opens it in the app. Each widget
 * shows all favorites or the ones picked for it ([FavoritesWidgetConfigure]).
 *
 * The app sends the favorites, their names and the texts in its language
 * ([save], from favorites_widget.dart); the widget fetches live arrivals
 * itself: when it's added, while the screen is on (not in battery saver)
 * every 30 seconds if the user allows exact alarms ("Alarms & reminders",
 * [canRefreshOften]) or else every minute, the shortest repeating alarm
 * Android allows, and when its refresh button is tapped.
 */
class FavoritesWidget : AppWidgetProvider() {

    companion object {
        private const val PREFS = "favorites_widget"
        private const val ACTION_REFRESH = "com.isaac.salamanca_bus.WIDGET_REFRESH"
        private const val ACTION_AUTO = "com.isaac.salamanca_bus.WIDGET_AUTO"
        /** With exact alarms allowed ([canRefreshOften]), and without. */
        private const val OFTEN_MS = 30_000L
        private const val AUTO_MS = 60_000L

        /** Live arrivals reach about this far ahead. */
        private const val HORIZON_MIN = 30

        /** Heights in dp, to fit as many stops and buses as the widget's size allows. */
        private const val HEADER_DP = 44
        private const val STOP_DP = 30
        private const val ROW_DP = 44
        private const val MAX_ROWS_PER_STOP = 5

        private val refreshing = AtomicBoolean(false)

        /** The app's favorites and texts ([data] as JSON), then a refresh. */
        fun save(context: Context, data: String) {
            val widgets = ids(context).isNotEmpty()
            // Each time the app opens, in case the alarm was lost (e.g. exact
            // alarms taken back, which cancels them).
            if (widgets) schedule(context, true)
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            if (prefs.getString("data", null) == data) return
            prefs.edit().putString("data", data).apply()
            if (!widgets) return
            render(context)
            refresh(context, null)
        }

        /** After an update or a reboot the auto-refresh alarm is gone. */
        fun restart(context: Context) {
            if (ids(context).isNotEmpty()) schedule(context, true)
        }

        private fun ids(context: Context): IntArray =
            AppWidgetManager.getInstance(context).getAppWidgetIds(ComponentName(context, FavoritesWidget::class.java))

        private fun schedule(context: Context, on: Boolean) {
            val alarms = context.getSystemService(AlarmManager::class.java)
            val intent = PendingIntent.getBroadcast(
                context, 0,
                Intent(context, FavoritesWidget::class.java).setAction(ACTION_AUTO),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            alarms.cancel(intent)
            if (!on) return
            // Not wakeup alarms: while the phone sleeps they wait, and fire
            // once it's woken up. Every 30 s takes one exact alarm after
            // another (each sets the next); repeating ones can't be shorter
            // than a minute.
            if (canRefreshOften(context)) {
                try {
                    alarms.setExact(AlarmManager.ELAPSED_REALTIME, SystemClock.elapsedRealtime() + OFTEN_MS, intent)
                    return
                } catch (e: SecurityException) {
                    // Taken back meanwhile.
                }
            }
            alarms.setRepeating(AlarmManager.ELAPSED_REALTIME, SystemClock.elapsedRealtime() + AUTO_MS, AUTO_MS, intent)
        }

        /** Whether the widget may refresh every 30 seconds: exact alarms allowed (always before Android 12). */
        fun canRefreshOften(context: Context) =
            Build.VERSION.SDK_INT < Build.VERSION_CODES.S || context.getSystemService(AlarmManager::class.java).canScheduleExactAlarms()

        /**
         * Fetches every favorite stop's arrivals off the main thread, keeps
         * them and draws the widgets again; then [done].
         */
        private fun refresh(context: Context, done: (() -> Unit)?) {
            val app = context.applicationContext
            if (!refreshing.compareAndSet(false, true)) return done?.invoke() ?: Unit
            Thread {
                try {
                    // Every stop some widget shows.
                    val data = Data.load(app)
                    val stops = ids(app).flatMap { stopsOf(app, data, it) }.map { it.first }.distinct()
                    val pool = Executors.newFixedThreadPool(stops.size.coerceIn(1, 4))
                    val fetched = stops.associateWith { ref -> pool.submit<JSONArray?> { fetchArrivals(ref) } }
                        .mapValues { (_, f) -> runCatching { f.get(9, TimeUnit.SECONDS) }.getOrNull() }
                    pool.shutdownNow()
                    val prefs = app.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                    val cache = runCatching { JSONObject(prefs.getString("arrivals", "{}")!!) }.getOrDefault(JSONObject())
                    val now = System.currentTimeMillis()
                    val failed = fetched.values.any { it == null }
                    for ((ref, list) in fetched) if (list != null) cache.put(ref, list)
                    val edit = prefs.edit()
                        .putString("arrivals", cache.toString())
                        .putLong(if (failed) "failedAt" else "updatedAt", now)
                    if (!failed) edit.remove("failedAt")
                    edit.apply()
                    render(app)
                } finally {
                    refreshing.set(false)
                    done?.invoke()
                }
            }.start()
        }

        /** "[line, destination, expected ms, distance m or -1]" for each bus listed, or null if the request failed. */
        private fun fetchArrivals(stop: String): JSONArray? = try {
            val url = URL("https://salamancadetransportes.com/api/siri/arrivals?stop=$stop")
            val conn = (url.openConnection() as HttpURLConnection).apply {
                connectTimeout = 8_000
                readTimeout = 8_000
                setRequestProperty("Accept", "application/json")
                setRequestProperty("User-Agent", "SalamancaBus/1.0")
            }
            try {
                if (conn.responseCode != 200) null
                else parseArrivals(conn.inputStream.bufferedReader(Charsets.UTF_8).use { it.readText() })
            } finally {
                conn.disconnect()
            }
        } catch (e: Exception) {
            null
        }

        private fun parseArrivals(body: String): JSONArray {
            val data = JSONObject(body).optJSONArray("data") ?: return JSONArray()
            val out = JSONArray()
            for (i in 0 until data.length()) {
                val a = data.optJSONObject(i) ?: continue
                val expected = parseTime(a.optString("expectedArrival")) ?: continue
                val distance = parseDistance(a.optString("distance"))
                // The feed keeps a bus for a moment after it leaves, behind the stop.
                if (distance != null && distance < -20) continue
                out.put(
                    JSONArray()
                        .put(a.optString("lineCode"))
                        // Some buses come with no direction: their line's name, as in the app.
                        .put(destinationOf(a.optString("directionName")).ifEmpty { a.optString("lineName") })
                        .put(expected)
                        .put(distance ?: -1)
                )
            }
            return out
        }

        /**
         * "2026-12-03T06:19:35.575Z" or "…+01:00" in ms; java.time needs
         * Android 8 and the widget runs on 7.
         */
        private fun parseTime(text: String): Long? = try {
            val plain = text.trim().replace(Regex("""\.\d+"""), "").replace(Regex("Z$"), "+00:00")
            SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ssXXX", Locale.US).apply { isLenient = false }.parse(plain)?.time
        } catch (e: Exception) {
            null
        }

        /** "Puente Ladrillo", also from "Cementerio (295) > Puente Ladrillo (309)". */
        private fun destinationOf(directionName: String) =
            directionName.substringAfterLast('>').trim().replace(Regex("""\s*\(\d+\)\s*$"""), "")

        /** Metres from "1033", "1367 m" or "1,4 km". */
        private fun parseDistance(text: String): Int? {
            val m = Regex("""^\s*(-?[\d.,]+)\s*(km|m)?\s*$""", RegexOption.IGNORE_CASE).find(text) ?: return null
            val value = m.groupValues[1].replace(',', '.').toDoubleOrNull() ?: return null
            return (if (m.groupValues[2].equals("km", ignoreCase = true)) value * 1000 else value).roundToInt()
        }

        // ---- Drawing ----

        class Data(
            /** (ref, name) in the user's order. */
            val stops: List<Pair<String, String>>,
            val colors: Map<String, Int>,
            val labels: Map<String, String>,
            /** Whether the app sent anything yet. */
            val known: Boolean,
        ) {
            companion object {
                fun load(context: Context): Data {
                    val raw = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString("data", null)
                        ?: return Data(emptyList(), emptyMap(), emptyMap(), false)
                    val j = runCatching { JSONObject(raw) }.getOrNull() ?: return Data(emptyList(), emptyMap(), emptyMap(), false)
                    val stops = j.optJSONArray("stops") ?: JSONArray()
                    val colors = j.optJSONObject("colors") ?: JSONObject()
                    val labels = j.optJSONObject("labels") ?: JSONObject()
                    return Data(
                        (0 until stops.length()).mapNotNull { i ->
                            stops.optJSONObject(i)?.let { it.optString("ref") to it.optString("name") }
                        },
                        colors.keys().asSequence().associateWith { colors.optLong(it).toInt() },
                        labels.keys().asSequence().associateWith { labels.optString(it) },
                        true,
                    )
                }
            }

            /** [labels]' text for [key] (or [english]), with §1, §2… replaced by [args]. */
            fun text(key: String, english: String, vararg args: Any): String {
                var s = labels[key] ?: english
                args.forEachIndexed { i, value -> s = s.replace("§${i + 1}", value.toString()) }
                return s
            }
        }

        /** One line and destination at a stop: its next bus and the one after. */
        private class Group(val line: String, val destination: String, val first: Long, val distance: Int?, val then: Long?)

        private fun groups(list: JSONArray?, now: Long): List<Group> {
            if (list == null) return emptyList()
            val byWay = LinkedHashMap<Pair<String, String>, MutableList<Pair<Long, Int?>>>()
            for (i in 0 until list.length()) {
                val a = list.optJSONArray(i) ?: continue
                val expected = a.optLong(2)
                // Gone a while ago (the list may be minutes old).
                if (expected < now - 60_000) continue
                byWay.getOrPut(a.optString(0) to a.optString(1)) { mutableListOf() } +=
                    expected to a.optInt(3, -1).takeIf { it >= 0 }
            }
            return byWay.map { (way, buses) ->
                val sorted = buses.sortedBy { it.first }
                Group(way.first, way.second, sorted[0].first, sorted[0].second, sorted.getOrNull(1)?.first)
            }.sortedBy { it.first }
        }

        /** The stops picked for widget [id] (FavoritesWidgetConfigure); empty for all favorites. */
        fun picked(context: Context, id: Int): List<String> {
            val raw = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString("stops_$id", null) ?: return emptyList()
            val list = runCatching { JSONArray(raw) }.getOrNull() ?: return emptyList()
            return (0 until list.length()).map { list.optString(it) }
        }

        /** Widget [id] shows [stops] from now on (all favorites when empty). */
        fun pick(context: Context, id: Int, stops: List<String>) {
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
                .putString("stops_$id", JSONArray(stops).toString())
                .apply()
            schedule(context, true)
            render(context)
            refresh(context, null)
        }

        /**
         * The (ref, name) of the stops widget [id] shows, in the favorites'
         * order: the ones picked for it that are still favorites, or all of
         * them when there are none.
         */
        private fun stopsOf(context: Context, data: Data, id: Int): List<Pair<String, String>> {
            val picked = picked(context, id).toSet()
            return data.stops.filter { it.first in picked }.ifEmpty { data.stops }
        }

        private fun render(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            for (id in ids(context)) {
                manager.updateAppWidget(id, build(context, manager.getAppWidgetOptions(id), id))
            }
        }

        private fun build(context: Context, options: Bundle?, id: Int): RemoteViews {
            val data = Data.load(context)
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val cache = runCatching { JSONObject(prefs.getString("arrivals", "{}")!!) }.getOrDefault(JSONObject())
            val now = System.currentTimeMillis()
            val pkg = context.packageName
            val views = RemoteViews(pkg, R.layout.widget_favorites)

            views.setTextViewText(R.id.widget_title, data.text("title", context.getString(R.string.widget_title)))
            views.setOnClickPendingIntent(R.id.widget_title, openApp(context, null))
            views.setOnClickPendingIntent(
                R.id.widget_refresh,
                PendingIntent.getBroadcast(
                    context, 1,
                    Intent(context, FavoritesWidget::class.java).setAction(ACTION_REFRESH),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                ),
            )
            views.setContentDescription(R.id.widget_refresh, data.text("refresh", "Refresh"))
            val updatedAt = prefs.getLong("updatedAt", 0)
            val failedAt = prefs.getLong("failedAt", 0)
            views.setTextViewText(
                R.id.widget_updated,
                when {
                    failedAt > updatedAt -> data.text("offline", "No connection")
                    updatedAt > 0 -> data.text("updated", "Updated §1", clock(updatedAt))
                    else -> ""
                },
            )

            views.removeAllViews(R.id.widget_rows)
            val message = when {
                !data.known -> context.getString(R.string.widget_open_app)
                data.stops.isEmpty() -> data.text("noFavorites", "Tap the star on any stop to see its next buses here.")
                else -> null
            }
            views.setViewVisibility(R.id.widget_message, if (message == null) View.GONE else View.VISIBLE)
            views.setTextViewText(R.id.widget_message, message ?: "")
            if (message != null) {
                views.setOnClickPendingIntent(R.id.widget_message, openApp(context, null))
                return views
            }

            // Fit as many stops as there's room for, each with one row at
            // least, then more rows for the first ones.
            val heightDp = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)?.takeIf { it > 0 } ?: 180
            var room = heightDp - HEADER_DP - 8
            val shown = stopsOf(context, data, id).map { (ref, name) -> Triple(ref, name, groups(cache.optJSONArray(ref), now)) }
            val count = (room / (STOP_DP + ROW_DP)).coerceIn(1, shown.size)
            room -= count * (STOP_DP + ROW_DP)
            for ((ref, name, groups) in shown.take(count)) {
                val open = openApp(context, ref)
                val header = RemoteViews(pkg, R.layout.widget_stop)
                header.setTextViewText(R.id.stop_name, name.ifEmpty { data.text("stop", "Stop §1", ref) })
                header.setTextViewText(R.id.stop_ref, if (name.isEmpty()) "" else ref)
                header.setOnClickPendingIntent(R.id.stop_header, open)
                views.addView(R.id.widget_rows, header)
                if (groups.isEmpty()) {
                    val row = RemoteViews(pkg, R.layout.widget_empty_row)
                    row.setTextViewText(
                        R.id.empty_text,
                        if (cache.has(ref)) data.text("noBuses", "No buses in the next §1 min", HORIZON_MIN) else "…",
                    )
                    row.setOnClickPendingIntent(R.id.empty_text, open)
                    views.addView(R.id.widget_rows, row)
                    continue
                }
                val extra = minOf(groups.size, MAX_ROWS_PER_STOP) - 1
                val more = minOf(extra, (room / ROW_DP).coerceAtLeast(0))
                room -= more * ROW_DP
                for (g in groups.take(1 + more)) views.addView(R.id.widget_rows, row(context, data, g, now, open))
            }
            return views
        }

        private fun row(context: Context, data: Data, g: Group, now: Long, open: PendingIntent): RemoteViews {
            val row = RemoteViews(context.packageName, R.layout.widget_arrival)
            val color = data.colors[g.line] ?: 0xFF757575.toInt()
            row.setInt(R.id.badge_shape, "setColorFilter", color)
            row.setTextViewText(R.id.badge_text, g.line)
            row.setTextColor(R.id.badge_text, if (luminance(color) > 0.45) 0xDE000000.toInt() else Color.WHITE)
            row.setTextViewText(R.id.arrival_destination, g.destination)
            val atStop = g.distance != null && g.distance <= 30
            row.setTextViewText(R.id.arrival_eta, if (atStop) data.text("atStop", "At the stop") else eta(data, g.first, now))
            row.setTextViewText(
                R.id.arrival_detail,
                listOfNotNull(
                    g.distance?.takeUnless { atStop }?.let { data.text("away", "§1 away", distance(it)) },
                    g.then?.let { data.text("then", "then §1", eta(data, it, now)) },
                ).joinToString(" · "),
            )
            row.setOnClickPendingIntent(R.id.arrival_row, open)
            return row
        }

        private fun eta(data: Data, at: Long, now: Long): String {
            val seconds = (at - now) / 1000
            val minutes = (seconds / 60.0).roundToInt()
            return when {
                seconds <= 30 -> data.text("arriving", "Arriving")
                minutes >= 60 -> data.text("atTime", "at §1", clock(at))
                else -> data.text("inMin", "in §1 min", minutes)
            }
        }

        /** The app, on [stopRef]'s page when given. */
        private fun openApp(context: Context, stopRef: String?): PendingIntent {
            val intent = Intent(context, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            if (stopRef != null) intent.putExtra(MainActivity.EXTRA_OPEN_STOP, stopRef)
            return PendingIntent.getActivity(
                context,
                // One per stop, so each keeps its own extra.
                if (stopRef == null) 100 else 1000 + (stopRef.hashCode() and 0xfffff),
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }

        private fun luminance(color: Int): Double {
            fun channel(c: Int): Double {
                val s = c / 255.0
                return if (s <= 0.03928) s / 12.92 else Math.pow((s + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * channel(Color.red(color)) + 0.7152 * channel(Color.green(color)) + 0.0722 * channel(Color.blue(color))
        }

        private fun clock(ms: Long) = SimpleDateFormat("HH:mm", Locale.getDefault()).format(Date(ms))

        private fun distance(m: Int) =
            if (m < 1000) "$m m" else String.format(Locale.US, "%.1f km", m / 1000.0)
    }

    override fun onEnabled(context: Context) = schedule(context, true)

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        val edit = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
        for (id in appWidgetIds) edit.remove("stops_$id")
        edit.apply()
    }

    override fun onDisabled(context: Context) = schedule(context, false)

    override fun onUpdate(context: Context, manager: AppWidgetManager, appWidgetIds: IntArray) {
        // Added, after a reboot, or every 30 minutes (updatePeriodMillis).
        schedule(context, true)
        render(context)
        val pending = goAsync()
        refresh(context) { pending.finish() }
    }

    override fun onAppWidgetOptionsChanged(context: Context, manager: AppWidgetManager, appWidgetId: Int, newOptions: Bundle) {
        // Resized: as many stops as fit.
        manager.updateAppWidget(appWidgetId, build(context, newOptions, appWidgetId))
    }

    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            // "Alarms & reminders" allowed: every 30 seconds from now on.
            AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED -> restart(context)
            ACTION_REFRESH -> {
                render(context)
                val pending = goAsync()
                refresh(context) { pending.finish() }
            }
            ACTION_AUTO -> {
                // The next one, when each exact alarm sets the next.
                if (canRefreshOften(context)) schedule(context, true)
                val power = context.getSystemService(PowerManager::class.java)
                // Only while someone may be looking, and not in battery saver.
                if (!power.isInteractive || power.isPowerSaveMode) return
                val pending = goAsync()
                refresh(context) { pending.finish() }
            }
            else -> super.onReceive(context, intent)
        }
    }
}
