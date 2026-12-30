import '../remote_config_service.dart';

/// Centralized AdMob unit IDs (Google official TEST IDs by default).
/// Replace with your production AdMob IDs before releasing.
class ADHelper {
  ADHelper._();

  static const String _testInterstitialId =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testBannerId = 'ca-app-pub-3940256099942544/6300978111';
  static const String _testNativeId = 'ca-app-pub-3940256099942544/2247696110';
  static const String _testOpenAppId = 'ca-app-pub-3940256099942544/9257395921';

  static String interAdID() {
    final list = RemoteConfigService.getFirebaseAdConfig().interAdList;
    return list.isNotEmpty ? list.first : _testInterstitialId;
  }

  static String bannerAdID(String adLabel) {
    final config = RemoteConfigService.getFirebaseAdConfig();
    final datum = config.adsData[adLabel];
    if (datum?.adUnitId != null && datum!.adUnitId!.isNotEmpty) {
      return datum.adUnitId!;
    }
    return config.bannerAdList.isNotEmpty
        ? config.bannerAdList.first
        : _testBannerId;
  }

  static String nativeAdID(String adLabel) {
    final config = RemoteConfigService.getFirebaseAdConfig();
    final datum = config.adsData[adLabel];
    if (datum?.adUnitId != null && datum!.adUnitId!.isNotEmpty) {
      return datum.adUnitId!;
    }
    return config.nativeAdList.isNotEmpty
        ? config.nativeAdList.first
        : _testNativeId;
  }

  static String openAdID() {
    final list = RemoteConfigService.getFirebaseAdConfig().openAppAdList;
    return list.isNotEmpty ? list.first : _testOpenAppId;
  }

  static bool isPlacementEnabled(String adLabel) {
    final config = RemoteConfigService.getFirebaseAdConfig();
    if (!config.showAds && !RemoteConfigService.showAds) return false;
    final datum = config.adsData[adLabel];
    if (datum != null) return datum.enable;
    return true;
  }
}
