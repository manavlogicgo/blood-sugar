package com.bloodsugar.tracker.blood_sugar_tracker

import android.content.Context
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.Button
import android.widget.ImageView
import android.widget.TextView
import com.google.android.gms.ads.nativead.AdChoicesView
import com.google.android.gms.ads.nativead.MediaView
import com.google.android.gms.ads.nativead.NativeAd
import com.google.android.gms.ads.nativead.NativeAdView
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugins.googlemobileads.GoogleMobileAdsPlugin
import io.flutter.plugins.googlemobileads.NativeAdFactory

/** One layout per native design. The IDs are used in ad_format.dart. */
object NativeAdFactories {
    private val layouts = mapOf(
        "listTileNativeAd" to R.layout.list_tile_native_ad,
        "nativeAd" to R.layout.medium_native_ad,
        "nativeAdMain" to R.layout.large_native_ad,
        "nativeAdMediaSquare" to R.layout.media_square_native_ad,
        "nativeAdLanguageLargeMedia" to R.layout.language_large_media_native_ad,
        "nativeAdExit" to R.layout.exit_native_ad,
        "splashFullNativeAd" to R.layout.splash_full_native_ad,
    )

    fun register(engine: FlutterEngine, context: Context) {
        for ((id, layout) in layouts) {
            GoogleMobileAdsPlugin.registerNativeAdFactory(
                engine,
                id,
                AppNativeAdFactory(context, layout, isFullScreen = id == "splashFullNativeAd"),
            )
        }
    }

    fun unregister(engine: FlutterEngine) {
        for (id in layouts.keys) {
            GoogleMobileAdsPlugin.unregisterNativeAdFactory(engine, id)
        }
    }
}

/** Fills any of the native layouts: views that a layout does not have are skipped. */
private class AppNativeAdFactory(
    private val context: Context,
    private val layoutId: Int,
    private val isFullScreen: Boolean,
) : NativeAdFactory {
    override fun createNativeAd(
        nativeAd: NativeAd,
        customOptions: MutableMap<String, Any>?,
    ): NativeAdView {
        val adView = LayoutInflater.from(context).inflate(layoutId, null) as NativeAdView

        fun color(key: String, fallback: Int): Int = try {
            Color.parseColor(customOptions?.get(key) as String)
        } catch (e: Exception) {
            fallback
        }

        val textColor = color("text", Color.BLACK)
        val subTextColor = color("subText", Color.DKGRAY)
        val buttonColor = color("button", 0xFF0663EC.toInt())
        val buttonTextColor = color("buttonText", Color.WHITE)

        adView.findViewById<TextView>(R.id.ad_badge).let {
            it.background?.mutate()?.setTint(buttonColor)
            it.setTextColor(buttonTextColor)
        }

        adView.findViewById<TextView>(R.id.ad_headline).let {
            it.text = nativeAd.headline
            it.setTextColor(textColor)
            adView.headlineView = it
        }

        adView.findViewById<TextView>(R.id.ad_body).let {
            it.text = nativeAd.body
            it.setTextColor(subTextColor)
            it.visibility = if (nativeAd.body.isNullOrEmpty()) View.GONE else View.VISIBLE
            adView.bodyView = it
        }

        adView.findViewById<Button>(R.id.ad_call_to_action).let {
            it.text = nativeAd.callToAction
            it.setTextColor(buttonTextColor)
            // Same look as the app's own buttons (common_button.dart).
            it.background = GradientDrawable().apply {
                setColor(buttonColor)
                cornerRadius =
                    dp(if (layoutId == R.layout.list_tile_native_ad) 8f else 12f)
            }
            it.visibility =
                if (nativeAd.callToAction.isNullOrEmpty()) View.INVISIBLE else View.VISIBLE
            adView.callToActionView = it
        }

        adView.findViewById<ImageView>(R.id.ad_icon).let {
            val icon = nativeAd.icon?.drawable
            val frame = it.parent as ViewGroup
            if (icon == null) {
                frame.visibility = View.GONE
            } else {
                it.setImageDrawable(icon)
                frame.clipToOutline = true
                adView.iconView = it
            }
        }

        adView.findViewById<MediaView?>(R.id.ad_media)?.let {
            (it.parent as ViewGroup).clipToOutline = true
            nativeAd.mediaContent?.let { content -> it.setMediaContent(content) }
            adView.mediaView = it
        }

        adView.findViewById<AdChoicesView?>(R.id.ad_choices)?.let { adView.adChoicesView = it }

        val background = color("background", Color.WHITE)
        adView.findViewById<View>(R.id.ad_container).let {
            if (isFullScreen) {
                it.setBackgroundColor(background)
            } else {
                it.background = GradientDrawable().apply {
                    setColor(background)
                    setStroke(dp(1f).toInt(), color("border", Color.LTGRAY))
                    cornerRadius =
                        dp(if (layoutId == R.layout.list_tile_native_ad) 12f else 16f)
                }
                it.clipToOutline = true
            }
        }

        // Last: this is when the SDK starts counting the impression.
        adView.setNativeAd(nativeAd)
        return adView
    }

    private fun dp(value: Float): Float = value * context.resources.displayMetrics.density
}
