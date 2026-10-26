package com.zenith.artha

import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.util.Log
import androidx.core.app.NotificationManagerCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {

    companion object {
        private const val CHANNEL = "artha/notifications"

        /** Channel to the running Flutter UI; null while it isn't attached. */
        @Volatile
        private var channel: MethodChannel? = null

        /** True while the activity is in the foreground. */
        @Volatile
        private var isResumed = false

        private val mainHandler = Handler(Looper.getMainLooper())

        /**
         * Tells the Flutter UI a wallet notification was queued so it imports
         * it right away. Replaces a periodic poll: nothing runs until a
         * notification actually arrives. While the app is in the background
         * the queue is simply drained on the next resume.
         */
        fun notifyWalletNotificationQueued() {
            if (!isResumed) return
            val target = channel ?: return

            mainHandler.post {
                target.invokeMethod("walletNotificationQueued", null)
            }
        }
    }

    override fun onResume() {
        super.onResume()
        isResumed = true
    }

    override fun onPause() {
        isResumed = false
        super.onPause()
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        channel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        channel!!.setMethodCallHandler { call, result ->
                when (call.method) {
                    "isNotificationAccessGranted" ->
                        result.success(isNotificationAccessGranted())

                    "openNotificationAccessSettings" ->
                        result.success(openNotificationAccessSettings())

                    "drainPendingWalletNotifications" ->
                        result.success(WalletNotificationQueue.drain(this))

                    "getSupportedWalletPackages" ->
                        result.success(
                            WalletCatalog.SUPPORTED.map { (packageName, name) ->
                                mapOf("package" to packageName, "name" to name)
                            },
                        )

                    "getEnabledWalletPackages" ->
                        result.success(
                            WalletNotificationQueue.enabledPackages(this).toList(),
                        )

                    "getWalletNotificationStatus" ->
                        result.success(WalletNotificationQueue.status(this))

                    "setEnabledWalletPackages" ->
                        result.success(setEnabledWalletPackages(call.arguments))

                    else -> result.notImplemented()
                }
            }
    }

    /** True when the user has enabled Artha under system Notification access. */
    private fun isNotificationAccessGranted(): Boolean {
        return NotificationManagerCompat.getEnabledListenerPackages(this)
            .contains(packageName)
    }

    /** Opens the system screen where notification access can be toggled. */
    private fun openNotificationAccessSettings(): Boolean {
        return try {
            val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
            true
        } catch (e: Exception) {
            Log.w("ArthaNotifications", "Could not open notification access settings", e)
            false
        }
    }

    private fun setEnabledWalletPackages(arguments: Any?): Boolean {
        val packages = (arguments as? List<*>)
            ?.filterIsInstance<String>()
            ?.toSet()
            ?: return false

        WalletNotificationQueue.setEnabledPackages(this, packages)
        return true
    }
}
