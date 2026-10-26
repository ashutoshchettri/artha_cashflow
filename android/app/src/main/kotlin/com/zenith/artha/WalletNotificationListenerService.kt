package com.zenith.artha

import android.app.Notification
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log
import org.json.JSONObject

/**
 * Reads notifications posted by wallet apps so Artha can record expenses and
 * income. Artha never posts notifications of its own; this service only
 * observes them, and only while the user has granted Notification access.
 *
 * Notifications from wallets the user supports are queued for the Flutter
 * layer, which parses them and writes the resulting transactions to the
 * database. Everything else is ignored.
 */
class WalletNotificationListenerService : NotificationListenerService() {

    override fun onListenerConnected() {
        isConnected = true
    }

    override fun onListenerDisconnected() {
        isConnected = false
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        val packageName = sbn?.packageName ?: return

        // Privacy filter: only wallets the user has chosen to support.
        if (packageName !in WalletNotificationQueue.enabledPackages(this)) return

        val notification = sbn.notification ?: return
        val extras = notification.extras ?: return

        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()
        val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()
        val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()

        if (title.isNullOrBlank() && text.isNullOrBlank() && bigText.isNullOrBlank()) {
            return
        }

        val entry = JSONObject().apply {
            put("key", sbn.key ?: "")
            put("package", packageName)
            put("wallet", WalletCatalog.displayName(packageName))
            put("title", title ?: "")
            put("text", text ?: "")
            put("bigText", bigText ?: "")
            put("postTime", notification.`when`)
        }

        Log.d(TAG, "queued wallet notification from $packageName")

        if (WalletNotificationQueue.enqueue(this, entry)) {
            MainActivity.notifyWalletNotificationQueued()
        }
    }

    companion object {
        private const val TAG = "ArthaNotifications"

        /**
         * Whether the system has bound this listener in the current process.
         *
         * Exposed through the status channel so the app can tell the user when
         * notifications are not reaching Artha at all, instead of showing an
         * import that silently does nothing.
         */
        @Volatile
        var isConnected = false
            private set
    }
}
