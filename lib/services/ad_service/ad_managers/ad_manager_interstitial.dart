import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../ad_format.dart';
import 'full_screen_ad_manager.dart';

class AdManagerInterstitial extends FullScreenAdManager<InterstitialAd> {
  @override
  AdFormat get format => AdFormat.interstitial;

  @override
  Duration get maxAge => const Duration(minutes: 55);

  @override
  void request(
    String unitId, {
    required void Function(InterstitialAd ad) onLoaded,
    required void Function(LoadAdError error) onFailed,
  }) =>
      InterstitialAd.load(
        adUnitId: unitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: onLoaded,
          onAdFailedToLoad: onFailed,
        ),
      );

  @override
  void setCallback(
    InterstitialAd ad,
    FullScreenContentCallback<InterstitialAd> callback,
  ) =>
      ad.fullScreenContentCallback = callback;

  @override
  Future<void> present(InterstitialAd ad) => ad.show();
}
