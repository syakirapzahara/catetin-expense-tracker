package com.catetin.app

import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel

/**
 * Reads payment notifications from other apps and forwards their text to Flutter
 * via the "catetin/notifications" EventChannel.
 *
 * To activate:
 *   1. Declare in AndroidManifest.xml (see bottom of this file for the snippet).
 *   2. User grants permission: Settings -> Special app access -> Notification access.
 *
 * We only forward notifications whose text looks like a payment (contains "Rp" or
 * currency keywords). Everything else is dropped to avoid flooding the parser.
 */
class NotificationService : NotificationListenerService() {

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        val extras = sbn.notification?.extras ?: return
        val title = extras.getCharSequence("android.title")?.toString() ?: ""
        val text  = extras.getCharSequence("android.text")?.toString()  ?: ""
        val big   = extras.getCharSequence("android.bigText")?.toString() ?: ""

        // Pick the richest available text; prefer bigText > text > title.
        val raw = when {
            big.isNotBlank()  -> big
            text.isNotBlank() -> text
            title.isNotBlank() -> title
            else -> return
        }

        // Simple pre-filter: only forward if it looks like a money notification.
        val isPayment = raw.contains("Rp", ignoreCase = false)
            || raw.contains("rupiah", ignoreCase = true)
            || raw.contains("transfer", ignoreCase = true)
            || raw.contains("bayar",   ignoreCase = true)
            || raw.contains("debit",   ignoreCase = true)
            || raw.contains("kredit",  ignoreCase = true)
            || raw.contains("masuk",   ignoreCase = true)
            || raw.contains("keluar",  ignoreCase = true)

        if (!isPayment) return

        // Push to the Flutter event sink. The sink is registered in MainActivity.
        NotificationEventSink.send(raw)
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification) {
        // Not needed for Catetin.
    }
}

/**
 * Singleton that holds the active Flutter EventChannel.EventSink so
 * NotificationService (which Android instantiates separately) can reach it.
 */
object NotificationEventSink {
    @Volatile
    var sink: EventChannel.EventSink? = null

    fun send(text: String) {
        // Post on the main thread -- Flutter channel requires it.
        android.os.Handler(android.os.Looper.getMainLooper()).post {
            sink?.success(text)
        }
    }
}

/*
 * ── AndroidManifest.xml snippet ─────────────────────────────────────────────
 * Add this inside <application> in android/app/src/main/AndroidManifest.xml:
 *
 *   <service
 *       android:name=".NotificationService"
 *       android:label="@string/app_name"
 *       android:permission="android.permission.BIND_NOTIFICATION_LISTENER_SERVICE"
 *       android:exported="true">
 *       <intent-filter>
 *           <action android:name="android.service.notification.NotificationListenerService" />
 *       </intent-filter>
 *   </service>
 * ────────────────────────────────────────────────────────────────────────────
 */
