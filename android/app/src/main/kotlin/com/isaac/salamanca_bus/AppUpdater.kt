package com.isaac.salamanca_bus

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import kotlin.concurrent.thread

/**
 * Installs a new version of the app itself, from a published APK: downloads
 * it straight into an Android [PackageInstaller] session and commits it.
 *
 * Android asks the user to confirm the first time (the app was installed by a
 * browser or file manager). On Android 12 and later, once the app has
 * installed itself, later updates can go through without asking; the app then
 * closes, and [PackageReplacedReceiver] says it was updated.
 */
object AppUpdater {
    const val PREFS = "updates"

    /** Download progress, 0 to 1, and failures, for the Flutter side. */
    @Volatile var onProgress: ((Double) -> Unit)? = null
    @Volatile var onFailed: ((String) -> Unit)? = null

    @Volatile private var running = false
    private val main = Handler(Looper.getMainLooper())

    /** Whether the user lets this app install apps (Android 8+ asks per app). */
    fun canInstall(context: Context) =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.O || context.packageManager.canRequestPackageInstalls()

    /**
     * Downloads [url] ([size] bytes, if known) and installs it. [labels] are
     * the texts of the "was updated" notification, in the app's language.
     */
    fun install(context: Context, url: String, size: Long, labels: Map<String, String>) {
        if (running) return
        running = true
        val app = context.applicationContext
        app.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().apply {
            labels.forEach { (key, value) -> putString(key, value) }
            putBoolean("expecting", true)
        }.apply()
        thread(name = "app-update") {
            val installer = app.packageManager.packageInstaller
            var sessionId = -1
            try {
                val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL).apply {
                    setAppPackageName(app.packageName)
                    if (size > 0) setSize(size)
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                        setRequireUserAction(PackageInstaller.SessionParams.USER_ACTION_NOT_REQUIRED)
                    }
                }
                sessionId = installer.createSession(params)
                installer.openSession(sessionId).use { session ->
                    download(url, size, session)
                    val flags = PendingIntent.FLAG_UPDATE_CURRENT or
                        (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) PendingIntent.FLAG_MUTABLE else 0)
                    val done = PendingIntent.getBroadcast(app, sessionId, Intent(app, UpdateReceiver::class.java), flags)
                    session.commit(done.intentSender)
                }
            } catch (e: Exception) {
                if (sessionId >= 0) runCatching { installer.abandonSession(sessionId) }
                fail(e.message ?: e.javaClass.simpleName)
            } finally {
                running = false
            }
        }
    }

    private fun download(url: String, size: Long, session: PackageInstaller.Session) {
        // Follows GitHub's redirect to its download server (https to https).
        val connection = URL(url).openConnection() as HttpURLConnection
        connection.connectTimeout = 15_000
        connection.readTimeout = 30_000
        try {
            if (connection.responseCode != HttpURLConnection.HTTP_OK) throw IOException("HTTP ${connection.responseCode}")
            val total = connection.contentLengthLong.takeIf { it > 0 } ?: size
            connection.inputStream.use { input ->
                session.openWrite("update.apk", 0, if (total > 0) total else -1).use { out ->
                    val buffer = ByteArray(64 * 1024)
                    var done = 0L
                    var shown = -1
                    while (true) {
                        val n = input.read(buffer)
                        if (n < 0) break
                        out.write(buffer, 0, n)
                        done += n
                        if (total > 0) {
                            val percent = (done * 100 / total).toInt()
                            if (percent != shown) {
                                shown = percent
                                val fraction = done.toDouble() / total
                                main.post { onProgress?.invoke(fraction) }
                            }
                        }
                    }
                    session.fsync(out)
                }
            }
        } finally {
            connection.disconnect()
        }
    }

    fun fail(reason: String) {
        main.post { onFailed?.invoke(reason) }
    }
}

/** Hears back from the install: asks the user to confirm when Android wants it. */
class UpdateReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (val status = intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)) {
            PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                val confirm = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    intent.getParcelableExtra(Intent.EXTRA_INTENT, Intent::class.java)
                } else {
                    @Suppress("DEPRECATION")
                    intent.getParcelableExtra(Intent.EXTRA_INTENT)
                }
                if (confirm == null) {
                    AppUpdater.fail("no confirmation screen")
                } else {
                    try {
                        context.startActivity(confirm.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                    } catch (e: Exception) {
                        AppUpdater.fail(e.message ?: "confirmation screen didn't open")
                    }
                }
            }
            // Being replaced now; PackageReplacedReceiver takes over.
            PackageInstaller.STATUS_SUCCESS -> Unit
            // The user said no: not an error to report.
            PackageInstaller.STATUS_FAILURE_ABORTED -> AppUpdater.fail("aborted")
            else -> AppUpdater.fail(intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE) ?: "status $status")
        }
    }
}

/**
 * After the app updated itself, says so in a notification that opens it: an
 * update that needs no confirmation closes the app without a word.
 */
class PackageReplacedReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_MY_PACKAGE_REPLACED) return
        // The widget's auto-refresh alarm doesn't survive the update.
        FavoritesWidget.restart(context)
        val prefs = context.getSharedPreferences(AppUpdater.PREFS, Context.MODE_PRIVATE)
        // Only for updates the app installed itself.
        if (!prefs.getBoolean("expecting", false)) return
        prefs.edit().putBoolean("expecting", false).apply()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) return
        val version = runCatching { context.packageManager.getPackageInfo(context.packageName, 0).versionName }.getOrNull() ?: ""
        val notifications = context.getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            notifications.createNotificationChannel(
                NotificationChannel(CHANNEL, prefs.getString("channel", null) ?: "App updates", NotificationManager.IMPORTANCE_DEFAULT)
            )
        }
        val open = PendingIntent.getActivity(
            context, 0,
            Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }
        val notification = builder
            .setSmallIcon(R.drawable.ic_stat_bus)
            .setContentTitle(prefs.getString("updatedTitle", null) ?: "Buses de Salamanca was updated")
            .setContentText((prefs.getString("updatedText", null) ?: "Now on version §1. Tap to open.").replace("§1", version))
            .setContentIntent(open)
            .setAutoCancel(true)
            .build()
        notifications.notify(CHANNEL, 1, notification)
    }

    companion object {
        private const val CHANNEL = "updates"
    }
}
