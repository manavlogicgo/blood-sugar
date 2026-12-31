import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../../theme/app_colors.dart';
import '../../../ui/splash/splash_full_native_ad_screen.dart';
import '../../log_event_manager.dart';
import '../ad_format.dart';
import '../ad_helper.dart';
import '../ad_services.dart';

/// Creates native ads, and shows them as a full screen.
class AdManagerNative {
  AdManagerNative._();

  /// Colors of the Android layout, so that the ad follows the app theme.
  static Map<String, Object> get _style {
    String hex(Color color) =>
        '#${color.toARGB32().toRadixString(16).padLeft(8, '0')}';
    return {
      'background': hex(AppColors.cardSurface),
      'border': hex(AppColors.dividerColor),
      'text': hex(AppColors.primaryText),
      'subText': hex(AppColors.secondaryText),
      'button': hex(AppColors.accentFill),
      'buttonText': hex(AppColors.onAccent),
    };
  }

  static NativeAd create(
    String unitId,
    String factoryId,
    NativeAdListener listener,
  ) =>
      NativeAd(
        adUnitId: unitId,
        factoryId: factoryId,
        request: const AdRequest(),
        customOptions: _style,
        listener: listener,
      );

  /// Loads first, so that no empty screen opens when there is no ad.
  /// Completes when the screen is closed: true if it was shown.
  static Future<bool> showFullScreen(
    String adLabel,
    List<String> unitIds, {
    required VoidCallback onShowed,
  }) async {
    for (final (index, unitId) in unitIds.indexed) {
      if (!ADService.canShowAds) return false;
      final ad = await _load(adLabel, unitId, index);
      if (ad == null) continue;
      final state = WidgetsBinding.instance.lifecycleState;
      // Premium may have started while the ad was loading, or the app open ad
      // of a return to the app may be on screen.
      if (!ADService.canShowAds ||
          ADService.isFullScreenAdShowing ||
          (state != null && state != AppLifecycleState.resumed)) {
        ad.dispose();
        return false;
      }
      onShowed();
      ADService.setFullScreenAdShowing(true);
      await Get.to<void>(
        () => SplashFullNativeAdScreen(ad: ad),
        transition: Transition.noTransition,
        preventDuplicates: false,
      );
      ADService.setFullScreenAdShowing(false);
      LogEventManager.logAdClose(adLabel, AdFormat.native);
      return true;
    }
    return false;
  }

  static Future<NativeAd?> _load(String adLabel, String unitId, int index) {
    const format = AdFormat.native;
    final result = Completer<NativeAd?>();
    LogEventManager.trackAdRequest(adLabel, format, unitId);
    final ad = create(
      unitId,
      NativeAdVariant.fullScreenFactoryId,
      NativeAdListener(
        onAdLoaded: (ad) {
          if (result.isCompleted) return;
          LogEventManager.trackAdMatchedRequest(adLabel, format, ad);
          LogEventManager.logAdLoad(adLabel, format);
          result.complete(ad as NativeAd);
        },
        onAdFailedToLoad: (ad, error) {
          LogEventManager.logAdFailed(adLabel, format, error);
          if (result.isCompleted) return;
          ad.dispose();
          result.complete(null);
        },
        onAdImpression: (_) => LogEventManager.logAdShow(adLabel, format),
        onAdClicked: (ad) => LogEventManager.logAdClick(adLabel, format, ad),
        onPaidEvent: (ad, micros, precision, currency) =>
            LogEventManager.logPaidAdEvent(
          adLabel,
          format,
          ad,
          revenue: micros / 1000000,
          precision: precision,
          currency: currency,
        ),
      ),
    );
    unawaited(ad.load());
    return result.future.timeout(
      ADHelper.loadTimeout(adLabel, format, index),
      onTimeout: () {
        result.complete(null);
        ad.dispose();
        return null;
      },
    );
  }
}
