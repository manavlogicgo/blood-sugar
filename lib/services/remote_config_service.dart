import '../data/models/firebase_ad_config_model.dart';

/// Local default config service (replaces Firebase Remote Config since there is no backend).
/// Flip [showAds] to `true` when ready to serve live/test AdMob ads.
class RemoteConfigService {
  RemoteConfigService._();

  static bool showAds = false;
  static int firstTimeUserOpenCount = 1;
  static int interstitialClickGap = 3;

  static FirebaseAdConfigModel _adConfig = FirebaseAdConfigModel.defaultConfig();

  static FirebaseAdConfigModel getFirebaseAdConfig() => _adConfig;

  static void updateAdConfig(FirebaseAdConfigModel config) {
    _adConfig = config;
  }

  static Future<void> init() async {
    _adConfig = FirebaseAdConfigModel.defaultConfig();
  }
}
