package com.bloodsugar.tracker.blood_sugar_tracker

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Intent
import android.content.pm.ShortcutInfo
import android.content.pm.ShortcutManager
import android.graphics.drawable.Icon
import android.net.Uri
import android.os.Build
import android.provider.Settings
import com.android.installreferrer.api.InstallReferrerClient
import com.android.installreferrer.api.InstallReferrerClient.InstallReferrerResponse
import com.android.installreferrer.api.InstallReferrerStateListener
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private companion object {
        const val SHORTCUT_EXTRA = "shortcut"
        const val PUSH_EXTRA = "push"

        /** Also in AndroidManifest.xml. */
        const val NOTIFICATION_CHANNEL = "general"
    }

    private var shortcutChannel: MethodChannel? = null
    private var notificationChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        NativeAdFactories.register(flutterEngine, this)
        shortcutChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "blood_sugar_tracker/shortcuts",
        ).apply {
            setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "takeShortcut" -> result.success(takeExtra(SHORTCUT_EXTRA))
                        "setUninstallShortcut" -> {
                            setUninstallShortcut(call.arguments as String?)
                            result.success(null)
                        }
                        "openAppInfo" -> {
                            startActivity(
                                Intent(
                                    Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                    Uri.fromParts("package", packageName, null),
                                ),
                            )
                            result.success(true)
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("failed", e.message, null)
                }
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "blood_sugar_tracker/install_referrer",
        ).setMethodCallHandler { call, result ->
            if (call.method == "getInstallReferrer") {
                readInstallReferrer(result)
            } else {
                result.notImplemented()
            }
        }
        createNotificationChannel()
        notificationChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "blood_sugar_tracker/notifications",
        ).apply {
            setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "show" -> {
                            showNotification(call.argument("title"), call.argument("body"))
                            result.success(null)
                        }
                        "takeTap" -> result.success(takeExtra(PUSH_EXTRA) != null)
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("failed", e.message, null)
                }
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "blood_sugar_tracker/consent",
        ).setMethodCallHandler { call, result ->
            if (call.method == "allowsAdPartners") {
                result.success(allowsAdPartners())
            } else {
                result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "blood_sugar_tracker/device_info",
        ).setMethodCallHandler { call, result ->
            if (call.method != "getDeviceInfo") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            try {
                result.success(DeviceInfo.read(this))
            } catch (e: Exception) {
                result.error("failed", e.message, null)
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        takeExtra(SHORTCUT_EXTRA)?.let { shortcutChannel?.invokeMethod("onShortcut", it) }
        takeExtra(PUSH_EXTRA)?.let { notificationChannel?.invokeMethod("onTap", null) }
    }

    /** What the shortcut or notification that opened the app says, only once. */
    private fun takeExtra(name: String): String? {
        val current = intent ?: return null
        val value = current.getStringExtra(name)
        current.removeExtra(name)
        // The recent apps list starts the app with its old intent again.
        val fromRecents = current.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        return if (fromRecents) null else value
    }

    /** Adds "Uninstall" to the menu of the app icon; removes it without a [label]. */
    private fun setUninstallShortcut(label: String?) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N_MR1) return
        val manager = getSystemService(ShortcutManager::class.java) ?: return
        if (label == null) {
            manager.removeAllDynamicShortcuts()
            return
        }
        val open = Intent(this, MainActivity::class.java)
            .setAction(Intent.ACTION_VIEW)
            .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            .putExtra(SHORTCUT_EXTRA, "uninstall")
        manager.dynamicShortcuts = listOf(
            ShortcutInfo.Builder(this, "uninstall")
                .setShortLabel(label)
                .setIcon(Icon.createWithResource(this, R.drawable.ic_shortcut_uninstall))
                .setIntent(open)
                .build(),
        )
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        getSystemService(NotificationManager::class.java)?.createNotificationChannel(
            NotificationChannel(
                NOTIFICATION_CHANNEL,
                "General",
                NotificationManager.IMPORTANCE_HIGH,
            ),
        )
    }

    /** For a message that comes while the app is open: Firebase shows none then. */
    @Suppress("DEPRECATION")
    private fun showNotification(title: String?, body: String?) {
        val open = PendingIntent.getActivity(
            this,
            0,
            Intent(this, MainActivity::class.java)
                .setAction("$packageName.PUSH_TAP")
                .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                .putExtra(PUSH_EXTRA, "tap"),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, NOTIFICATION_CHANNEL)
        } else {
            Notification.Builder(this).setPriority(Notification.PRIORITY_HIGH)
        }
        val notification = builder
            .setSmallIcon(R.drawable.ic_notification)
            .setColor(getColor(R.color.ic_launcher_background))
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setContentIntent(open)
            .setAutoCancel(true)
            .build()
        getSystemService(NotificationManager::class.java)
            ?.notify(System.currentTimeMillis().toInt(), notification)
    }

    /**
     * The answer to Google's consent message, in the standard format it is saved
     * in: storing data (1), and creating (3) and using (4) an ads profile.
     */
    private fun allowsAdPartners(): Boolean {
        val saved = getSharedPreferences("${packageName}_preferences", MODE_PRIVATE)
        val purposes = saved.getString("IABTCF_PurposeConsents", null) ?: return false
        return listOf(1, 3, 4).all { purposes.getOrNull(it - 1) == '1' }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        shortcutChannel = null
        notificationChannel = null
        NativeAdFactories.unregister(flutterEngine)
        super.cleanUpFlutterEngine(flutterEngine)
    }

    /**
     * Replies with the raw referrer Google Play stored for this install, or an
     * empty string when Play does not support it. Replies with an error when
     * asking again later may work. `AttributionService` interprets the value.
     */
    private fun readInstallReferrer(result: MethodChannel.Result) {
        var replied = false
        fun reply(action: () -> Unit) {
            if (replied) return
            replied = true
            action()
        }

        try {
            val client = InstallReferrerClient.newBuilder(applicationContext).build()
            client.startConnection(object : InstallReferrerStateListener {
                override fun onInstallReferrerSetupFinished(responseCode: Int) {
                    try {
                        when (responseCode) {
                            InstallReferrerResponse.OK -> {
                                val referrer = client.installReferrer.installReferrer ?: ""
                                reply { result.success(referrer) }
                            }
                            InstallReferrerResponse.FEATURE_NOT_SUPPORTED ->
                                reply { result.success("") }
                            else ->
                                reply { result.error("unavailable", "code $responseCode", null) }
                        }
                        client.endConnection()
                    } catch (e: Exception) {
                        reply { result.error("failed", e.message, null) }
                    }
                }

                override fun onInstallReferrerServiceDisconnected() {
                    reply { result.error("disconnected", null, null) }
                }
            })
        } catch (e: Exception) {
            reply { result.error("failed", e.message, null) }
        }
    }
}
