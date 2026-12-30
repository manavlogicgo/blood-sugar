import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../ad_helper.dart';
import '../ads_logger.dart';

class AdManagerNative {
  AdManagerNative._();

  static NativeAd load({
    required String placement,
    required void Function(NativeAd ad) onLoaded,
    required void Function(LoadAdError error) onFailed,
  }) {
    final ad = NativeAd(
      adUnitId: ADHelper.nativeAdID(placement),
      request: const AdRequest(),
      listener: NativeAdListener(
        onAdLoaded: (ad) {
          AdsLogger.log('Native loaded: $placement', tag: 'AD LOADED');
          onLoaded(ad as NativeAd);
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          AdsLogger.log('Native failed ($placement): ${error.message}');
          onFailed(error);
        },
      ),
      nativeTemplateStyle: NativeTemplateStyle(
        templateType: TemplateType.small,
      ),
    );
    ad.load();
    return ad;
  }
}
