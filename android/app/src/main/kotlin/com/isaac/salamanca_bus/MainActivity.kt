package com.isaac.salamanca_bus

import android.Manifest
import android.app.NotificationManager
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    companion object {
        /** Stop to open, set by a followed bus's notification. */
        const val EXTRA_OPEN_STOP = "openStop"
        private const val CHANNEL = "salamanca_bus/follow"
        private const val UPDATE_CHANNEL = "salamanca_bus/update"
        private const val WIDGET_CHANNEL = "salamanca_bus/widget"
        private const val REQUEST_NOTIFICATIONS = 7
        private const val REQUEST_UPDATE_NOTIFICATIONS = 8
    }

    private var channel: MethodChannel? = null

    /** A follow request waiting for the notification permission answer. */
    private var pendingFollow: Pair<Map<String, Any?>, MethodChannel.Result>? = null

    /** An update waiting for the notification permission answer. */
    private var pendingUpdate: Pair<Map<*, *>, MethodChannel.Result>? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        channel = ch
        ch.setMethodCallHandler { call, result ->
            when (call.method) {
                "supported" -> result.success(Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                "followed" -> result.success(synchronized(BusFollowService.followed) { BusFollowService.followed.toList() })
                "follow" -> {
                    @Suppress("UNCHECKED_CAST")
                    follow(call.arguments as Map<String, Any?>, result)
                }
                "unfollow" -> {
                    unfollowBus(call.arguments as String)
                    result.success(null)
                }
                "takeLaunchStop" -> {
                    result.success(intent.getStringExtra(EXTRA_OPEN_STOP))
                    intent.removeExtra(EXTRA_OPEN_STOP)
                }
                "openSettings" -> {
                    startActivity(
                        Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                            .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                    )
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        BusFollowService.onChange = { ch.invokeMethod("changed", null) }

        val updates = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, UPDATE_CHANNEL)
        updates.setMethodCallHandler { call, result ->
            when (call.method) {
                // Answers "started", or "permission" after opening the screen
                // where the user lets this app install updates.
                "install" -> {
                    val args = call.arguments as Map<*, *>
                    if (!AppUpdater.canInstall(this)) {
                        startActivity(
                            Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:$packageName"))
                        )
                        result.success("permission")
                    } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                        checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
                    ) {
                        // An update without confirmation closes the app; a
                        // notification then says it was updated. Installs
                        // whatever the answer.
                        pendingUpdate?.let { (waiting, answer) -> startUpdate(waiting, answer) }
                        pendingUpdate = args to result
                        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), REQUEST_UPDATE_NOTIFICATIONS)
                    } else {
                        startUpdate(args, result)
                    }
                }
                else -> result.notImplemented()
            }
        }
        // The favorites, their names and texts for the home screen widget.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, WIDGET_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "save" -> {
                    FavoritesWidget.save(this, call.arguments as String)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        AppUpdater.onProgress = { updates.invokeMethod("progress", it) }
        AppUpdater.onFailed = { updates.invokeMethod("failed", it) }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        BusFollowService.onChange = null
        AppUpdater.onProgress = null
        AppUpdater.onFailed = null
        channel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        intent.getStringExtra(EXTRA_OPEN_STOP)?.let { channel?.invokeMethod("openStop", it) }
    }

    private fun startUpdate(args: Map<*, *>, result: MethodChannel.Result) {
        val labels = (args["labels"] as? Map<*, *>)?.entries?.associate { "${it.key}" to "${it.value}" } ?: emptyMap()
        AppUpdater.install(this, "${args["url"]}", (args["size"] as? Number)?.toLong() ?: 0L, labels)
        result.success("started")
    }

    /** Answers "ok", "denied" (notifications not allowed) or "unsupported". */
    private fun follow(args: Map<String, Any?>, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return result.success("unsupported")
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) {
            pendingFollow?.second?.success("denied")
            pendingFollow = args to result
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), REQUEST_NOTIFICATIONS)
            return
        }
        startFollowing(args, result)
    }

    private fun startFollowing(args: Map<String, Any?>, result: MethodChannel.Result) {
        if (!getSystemService(NotificationManager::class.java).areNotificationsEnabled()) {
            return result.success("denied")
        }
        (args["labels"] as? Map<*, *>)?.let { labels ->
            BusFollowService.labels = labels.entries.associate { "${it.key}" to "${it.value}" }
        }
        followBus(args - "labels")
        result.success("ok")
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQUEST_UPDATE_NOTIFICATIONS) {
            pendingUpdate?.let { (args, result) -> startUpdate(args, result) }
            pendingUpdate = null
            return
        }
        if (requestCode != REQUEST_NOTIFICATIONS) return
        val (args, result) = pendingFollow ?: return
        pendingFollow = null
        if (grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) {
            startFollowing(args, result)
        } else {
            result.success("denied")
        }
    }
}
