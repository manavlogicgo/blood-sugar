import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../log_event_manager.dart';
import '../remote_config_service.dart';
import 'ad_helper.dart';
import 'ad_managers/ad_manager_app_open.dart';
import 'ad_managers/ad_manager_interstitial.dart';
import 'ads_logger.dart';

/// Main ad service facade matching sample.zip architecture.
class ADService {
  ADService._();

  static bool _initialized = false;
  static DateTime? _suppressOpenAdUntil;
  static int _actionCounter = 0;

  static Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    await RemoteConfigService.init();
    if (!RemoteConfigService.showAds) {
      AdsLogger.log('Ads disabled via RemoteConfigService.showAds = false');
      return;
    }
    try {
      await MobileAds.instance.initialize();
      AdManagerInterstitial.preload();
      AdManagerAppOpen.preload();
    } catch (e) {
      AdsLogger.log('MobileAds init error: $e');
    }
  }

  static void suppressBackgroundOpenAdFor([
    Duration duration = const Duration(seconds: 5),
  ]) {
    _suppressOpenAdUntil = DateTime.now().add(duration);
  }

  static bool get isBackgroundOpenAdSuppressed {
    if (_suppressOpenAdUntil == null) return false;
    return DateTime.now().isBefore(_suppressOpenAdUntil!);
  }

  static Future<void> showInterstitial(
    String placement, {
    bool force = false,
    VoidCallback? onComplete,
  }) async {
    if (!ADHelper.isPlacementEnabled(placement)) {
      onComplete?.call();
      return;
    }
    if (!force) {
      _actionCounter++;
      if (_actionCounter % RemoteConfigService.interstitialClickGap != 0) {
        onComplete?.call();
        return;
      }
    }
    final shown = await AdManagerInterstitial.show(placement);
    if (shown) {
      LogEventManager.logAdShown(placement: placement, type: 'interstitial');
    }
    onComplete?.call();
  }

  static Future<void> showAppOpenIfAvailable(String placement) async {
    if (!ADHelper.isPlacementEnabled(placement)) return;
    if (isBackgroundOpenAdSuppressed) return;
    final shown = await AdManagerAppOpen.show(placement);
    if (shown) {
      LogEventManager.logAdShown(placement: placement, type: 'app_open');
    }
  }
}
