package com.bloodsugar.tracker.blood_sugar_tracker

import android.app.Activity
import android.app.ActivityManager
import android.content.Context
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.Build
import android.os.Environment
import android.os.PowerManager
import android.os.StatFs

/** Values of the `device_info` event. Nothing here identifies the user. */
object DeviceInfo {
    private const val MB = 1024L * 1024L

    fun read(activity: Activity): Map<String, Any> {
        val memory = ActivityManager.MemoryInfo()
        (activity.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager)
            .getMemoryInfo(memory)
        val power = activity.getSystemService(Context.POWER_SERVICE) as PowerManager
        val (network, networkType) = network(activity)
        return mapOf(
            "cpu_cores" to Runtime.getRuntime().availableProcessors(),
            "ram_total_mb" to memory.totalMem / MB,
            "ram_avail_mb" to memory.availMem / MB,
            "storage_total_gb" to
                StatFs(Environment.getDataDirectory().path).totalBytes / (1024L * MB),
            "is_emulator" to if (isEmulator()) 1 else 0,
            "refresh_rate" to refreshRate(activity),
            "power_save" to if (power.isPowerSaveMode) 1 else 0,
            "network" to network,
            "network_type" to networkType,
        )
    }

    private fun refreshRate(activity: Activity): Int {
        val display = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            activity.display
        } else {
            @Suppress("DEPRECATION")
            activity.windowManager.defaultDisplay
        }
        return Math.round(display?.refreshRate ?: 60f)
    }

    private fun isEmulator(): Boolean =
        Build.FINGERPRINT.startsWith("generic") ||
            Build.FINGERPRINT.startsWith("unknown") ||
            Build.MODEL.contains("google_sdk", ignoreCase = true) ||
            Build.MODEL.contains("Emulator", ignoreCase = true) ||
            Build.MODEL.contains("Android SDK built for", ignoreCase = true) ||
            Build.MANUFACTURER.contains("Genymotion", ignoreCase = true) ||
            Build.HARDWARE.contains("goldfish", ignoreCase = true) ||
            Build.HARDWARE.contains("ranchu", ignoreCase = true)

    private fun network(context: Context): Pair<String, String> {
        val manager =
            context.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        val caps = manager.getNetworkCapabilities(manager.activeNetwork)
        return when {
            caps == null -> "none" to "none"
            caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) ||
                caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET) -> "wifi" to "wifi"
            caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) ->
                "mobile" to mobileType(caps)
            else -> "none" to "none"
        }
    }

    /** An estimate from the speed: the exact type needs a phone permission. */
    private fun mobileType(caps: NetworkCapabilities): String {
        val kbps = caps.linkDownstreamBandwidthKbps
        return when {
            kbps <= 0 -> "4g"
            kbps < 300 -> "2g"
            kbps < 5_000 -> "3g"
            kbps < 100_000 -> "4g"
            else -> "5g"
        }
    }
}
