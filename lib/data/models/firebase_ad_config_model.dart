class FirebaseAdConfigModel {
  final bool showAds;
  final List<String> interAdList;
  final List<String> bannerAdList;
  final List<String> nativeAdList;
  final List<String> openAppAdList;
  final Map<String, AdsDatum> adsData;

  FirebaseAdConfigModel({
    this.showAds = false,
    this.interAdList = const [],
    this.bannerAdList = const [],
    this.nativeAdList = const [],
    this.openAppAdList = const [],
    this.adsData = const {},
  });

  factory FirebaseAdConfigModel.defaultConfig() {
    return FirebaseAdConfigModel(
      showAds: false,
      interAdList: const ['ca-app-pub-3940256099942544/1033173712'],
      bannerAdList: const ['ca-app-pub-3940256099942544/6300978111'],
      nativeAdList: const ['ca-app-pub-3940256099942544/2247696110'],
      openAppAdList: const ['ca-app-pub-3940256099942544/9257395921'],
      adsData: const {},
    );
  }
}

class AdsDatum {
  final bool enable;
  final String? adsType;
  final String? adUnitId;
  final List<String>? adUnitList;
  final String? layout;

  const AdsDatum({
    this.enable = true,
    this.adsType,
    this.adUnitId,
    this.adUnitList,
    this.layout,
  });
}
