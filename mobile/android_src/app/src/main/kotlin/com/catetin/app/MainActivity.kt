package com.catetin.app

import android.content.Intent
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/**
 * Entry point for the Android app.
 *
 * Wires two Flutter platform channels:
 *
 *   "catetin/notifications"          — EventChannel
 *       Streams raw notification text from NotificationService -> Dart.
 *       The Dart side (NotificationCapture) listens here.
 *
 *   "catetin/notifications/control"  — MethodChannel
 *       Handles permission queries and opening the settings screen.
 *       Methods:
 *         "hasPermission" -> Boolean  (is Notification Access granted?)
 *         "openSettings"  -> void     (open Android Notification Access screen)
 */
class MainActivity : FlutterActivity() {

    companion object {
        private const val EVENTS_CHANNEL  = "catetin/notifications"
        private const val CONTROL_CHANNEL = "catetin/notifications/control"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // ── EventChannel: stream notifications to Dart ───────────────────────
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENTS_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                    // Store the sink so NotificationService can reach it.
                    NotificationEventSink.sink = events
                }

                override fun onCancel(arguments: Any?) {
                    NotificationEventSink.sink = null
                }
            })

        // ── MethodChannel: permission helpers ────────────────────────────────
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CONTROL_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasPermission" -> {
                        result.success(isNotificationAccessGranted())
                    }
                    "openSettings" -> {
                        startActivity(
                            Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
                                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        )
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /**
     * Returns true if the user has granted Notification Access for this app.
     * Uses the enabled_notification_listeners secure setting (no special permission needed
     * to READ it — only the user can GRANT the listener access via Settings).
     */
    private fun isNotificationAccessGranted(): Boolean {
        val flat = Settings.Secure.getString(
            contentResolver,
            "enabled_notification_listeners"
        ) ?: return false
        return flat.contains(packageName)
    }
}
