import 'dart:async';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../../log_event_manager.dart';
import '../ad_helper.dart';
import '../ads_logger.dart';

class AdManagerInterstitial {
  AdManagerInterstitial._();

  static InterstitialAd? _ad;
  static bool _isLoading = false;

  static void preload() {
    if (_isLoading || _ad != null) return;
    _isLoading = true;
    InterstitialAd.load(
      adUnitId: ADHelper.interAdID(),
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _ad = ad;
          _isLoading = false;
          AdsLogger.log('Interstitial loaded', tag: 'AD LOADED');
        },
        onAdFailedToLoad: (error) {
          _isLoading = false;
          AdsLogger.log('Interstitial failed: ${error.message}');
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
          type: 'interstitial',
          error: error.message,
        );
        if (!completer.isCompleted) completer.complete(false);
      },
    );
    await ad.show();
    return completer.future;
  }
}
