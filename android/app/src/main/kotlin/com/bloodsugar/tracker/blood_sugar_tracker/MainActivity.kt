package com.bloodsugar.tracker.blood_sugar_tracker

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
    }

    private var shortcutChannel: MethodChannel? = null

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
                        "takeShortcut" -> result.success(takeShortcut())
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
        takeShortcut()?.let { shortcutChannel?.invokeMethod("onShortcut", it) }
    }

    /** The shortcut that opened the app, only once. */
    private fun takeShortcut(): String? {
        val current = intent ?: return null
        val shortcut = current.getStringExtra(SHORTCUT_EXTRA)
        current.removeExtra(SHORTCUT_EXTRA)
        // The recent apps list starts the app with its old intent again.
        val fromRecents = current.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        return if (fromRecents) null else shortcut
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

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        shortcutChannel = null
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
