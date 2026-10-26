package com.zenith.artha

import android.content.Context
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject

/**
 * A tiny durable queue of wallet notifications waiting to be parsed by the
 * Flutter layer.
 *
 * Notification callbacks run even when no Flutter engine is alive, so the
 * service cannot write to the Drift database directly. Instead it drops the
 * raw notification text here and the Flutter side drains it and performs the
 * parsing, de-duplication and transfer matching against the real database.
 *
 * All access is synchronized because [WalletNotificationListenerService] and
 * [MainActivity] may run on different threads within the same process.
 */
object WalletNotificationQueue {

    private const val TAG = "ArthaNotifications"
    private const val PREFS = "artha_wallet_notifications"
    private const val KEY_PENDING = "pending"
    private const val KEY_ENABLED = "enabled_packages"
    private const val KEY_LAST_QUEUED_AT = "last_queued_at"
    private const val KEY_QUEUED_TOTAL = "queued_total"

    /** Keeps the on-disk queue bounded if the app is never opened. */
    private const val MAX_PENDING = 200

    /**
     * In-memory copy of the enabled packages.
     *
     * [WalletNotificationListenerService] consults this for every notification
     * posted by the system, so the filter must not hit SharedPreferences each
     * time. It is refreshed whenever [setEnabledPackages] runs.
     */
    @Volatile
    private var enabledCache: Set<String>? = null

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    /** Queues [entry]; returns false when it was an identical re-post. */
    @Synchronized
    fun enqueue(context: Context, entry: JSONObject): Boolean {
        val store = prefs(context)

        val pending = try {
            JSONArray(store.getString(KEY_PENDING, "[]"))
        } catch (e: Exception) {
            Log.w(TAG, "Discarding unreadable wallet notification queue", e)
            JSONArray()
        }

        val key = entry.optString("key")
        var replaced = false

        // Android re-delivers a notification every time it is updated (same
        // StatusBarNotification key). Collapse those instead of rewriting the
        // queue to disk for content we already hold.
        if (key.isNotEmpty()) {
            for (i in 0 until pending.length()) {
                val existing = pending.optJSONObject(i) ?: continue
                if (existing.optString("key") != key) continue

                if (existing.optString("title") == entry.optString("title") &&
                    existing.optString("text") == entry.optString("text") &&
                    existing.optString("bigText") == entry.optString("bigText")
                ) {
                    // Identical re-post: nothing new to queue.
                    return false
                }

                // Updated notification: replace the stale copy in place.
                pending.put(i, entry)
                replaced = true
                break
            }
        }

        if (!replaced) {
            pending.put(entry)
        }

        // Drop the oldest entries once the cap is reached.
        while (pending.length() > MAX_PENDING) {
            pending.remove(0)
        }

        // `apply()` commits to memory immediately and writes to disk off the
        // calling thread. `commit()` would block — and fsync — the notification
        // callback for every message, which burns CPU and battery under a burst
        // of notifications.
        store.edit()
            .putString(KEY_PENDING, pending.toString())
            .putLong(KEY_LAST_QUEUED_AT, System.currentTimeMillis())
            .putInt(KEY_QUEUED_TOTAL, store.getInt(KEY_QUEUED_TOTAL, 0) + 1)
            .apply()

        return true
    }

    /**
     * Diagnostic counters for the app's wallet-notifications page: whether the
     * listener is bound, when it last saw a wallet notification, and how many
     * are waiting to be imported.
     */
    @Synchronized
    fun status(context: Context): Map<String, Any?> {
        val store = prefs(context)
        val pending = try {
            JSONArray(store.getString(KEY_PENDING, "[]") ?: "[]").length()
        } catch (e: Exception) {
            0
        }

        return mapOf(
            "connected" to WalletNotificationListenerService.isConnected,
            "lastQueuedAt" to store.getLong(KEY_LAST_QUEUED_AT, 0L),
            "queuedTotal" to store.getInt(KEY_QUEUED_TOTAL, 0),
            "pending" to pending,
        )
    }

    /** Returns every queued notification and clears the queue atomically. */
    @Synchronized
    fun drain(context: Context): List<Map<String, Any?>> {
        val store = prefs(context)
        val raw = store.getString(KEY_PENDING, "[]") ?: "[]"

        // Clear first so an enqueue racing with this call is not lost. `apply()`
        // updates the in-memory value synchronously, so the racing enqueue still
        // observes an empty queue.
        store.edit().putString(KEY_PENDING, "[]").apply()

        val result = mutableListOf<Map<String, Any?>>()

        try {
            val pending = JSONArray(raw)
            for (i in 0 until pending.length()) {
                val entry = pending.optJSONObject(i) ?: continue
                result.add(
                    mapOf(
                        "package" to entry.optString("package"),
                        "wallet" to entry.optString("wallet"),
                        "title" to entry.optString("title"),
                        "text" to entry.optString("text"),
                        "bigText" to entry.optString("bigText"),
                        "postTime" to entry.optLong("postTime"),
                    ),
                )
            }
        } catch (e: Exception) {
            Log.w(TAG, "Discarding unreadable wallet notification queue", e)
        }

        return result
    }

    /**
     * The packages the user currently wants Artha to read. Falls back to the
     * built-in catalog before the Flutter layer has saved any preference.
     *
     * The resolved set is cached in memory because this runs on every posted
     * notification.
     */
    @Synchronized
    fun enabledPackages(context: Context): Set<String> {
        enabledCache?.let { return it }

        val saved = prefs(context).getStringSet(KEY_ENABLED, null)

        // Only an *absent* preference falls back to the full catalog. A set
        // the user saved as empty means "read nothing" and must be honoured,
        // otherwise turning every wallet off would silently turn them all back
        // on.
        val resolved = if (saved == null) {
            WalletCatalog.SUPPORTED.keys.toSet()
        } else {
            saved.toSet()
        }

        enabledCache = resolved

        return resolved
    }

    @Synchronized
    fun setEnabledPackages(context: Context, packages: Collection<String>) {
        val resolved = packages.toSet()
        enabledCache = resolved

        prefs(context)
            .edit()
            .putStringSet(KEY_ENABLED, resolved)
            .apply()
    }
}
