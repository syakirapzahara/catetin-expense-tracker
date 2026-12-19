package com.catetin.catetin

import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import io.flutter.plugin.common.EventChannel

class NotificationService : NotificationListenerService() {

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        val extras = sbn.notification?.extras ?: return
        val title = extras.getCharSequence("android.title")?.toString() ?: ""
        val text = extras.getCharSequence("android.text")?.toString() ?: ""
        val big = extras.getCharSequence("android.bigText")?.toString() ?: ""

        val raw = when {
            big.isNotBlank() -> big
            text.isNotBlank() -> text
            title.isNotBlank() -> title
            else -> return
        }

        val isPayment = raw.contains("Rp", ignoreCase = false)
            || raw.contains("rupiah", ignoreCase = true)
            || raw.contains("transfer", ignoreCase = true)
            || raw.contains("bayar", ignoreCase = true)
            || raw.contains("debit", ignoreCase = true)
            || raw.contains("kredit", ignoreCase = true)
            || raw.contains("masuk", ignoreCase = true)
            || raw.contains("keluar", ignoreCase = true)

        if (!isPayment) return

        NotificationEventSink.send(raw)
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification) {
        // Not needed for Catetin.
    }
}

object NotificationEventSink {
    @Volatile
    var sink: EventChannel.EventSink? = null

    fun send(text: String) {
        android.os.Handler(android.os.Looper.getMainLooper()).post {
            sink?.success(text)
        }
    }
}
