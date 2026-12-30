import 'dart:async';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../../log_event_manager.dart';
import '../ad_helper.dart';
import '../ads_logger.dart';

class AdManagerAppOpen {
  AdManagerAppOpen._();

  static AppOpenAd? _ad;
  static bool _isLoading = false;

  static void preload() {
    if (_isLoading || _ad != null) return;
    _isLoading = true;
    AppOpenAd.load(
      adUnitId: ADHelper.openAdID(),
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _ad = ad;
          _isLoading = false;
          AdsLogger.log('AppOpen loaded', tag: 'AD LOADED');
        },
        onAdFailedToLoad: (error) {
          _isLoading = false;
          AdsLogger.log('AppOpen failed: ${error.message}');
        },
      ),
    );
  }

  static Future<bool> show(String placement) async {
    if (_ad == null) {
      preload();
      return false;
    }
    final completer = Completer<bool>();
    final ad = _ad!;
    _ad = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        preload();
        if (!completer.isCompleted) completer.complete(true);
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        preload();
        LogEventManager.logAdFailed(
          placement: placement,
          type: 'app_open',
          error: error.message,
        );
        if (!completer.isCompleted) completer.complete(false);
      },
    );
    await ad.show();
    return completer.future;
  }
}
