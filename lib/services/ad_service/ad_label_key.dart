enum AdPosition { top, middle, bottom }

/// Default ad type and the positions a screen offers, the first one being the
/// default. Remote Config can change both (`adsType`, `position`).
class AdPlacement {
  const AdPlacement(this.type, [this.positions = const []]);

  final String type;
  final List<AdPosition> positions;
}

/// Every ad placement of the app: the keys of `ads_data` in Remote Config and
/// the `ad_label` of the ad events.
class ADLabelKey {
  ADLabelKey._();

  // ── Launch ────────────────────────────────────────────────────────────────
  static const splashStart = 'splash_start';
  static const backgroundOpenApp = 'background_open_app';

  // ── Language & onboarding ─────────────────────────────────────────────────
  static const languageScreen = 'language_screen';
  static const settingLanguage = 'setting_language';
  static const onboarding1 = 'onboarding_1';
  static const onboarding1NextPage = 'onboarding_1_next_page';
  static const onboarding2 = 'onboarding_2';
  static const onboarding2NextPage = 'onboarding_2_next_page';
  static const onboarding3 = 'onboarding_3';
  static const onboarding3NextPage = 'onboarding_3_next_page';
  static const unitScreen = 'unit_screen';
  static const unitScreenNextPage = 'unit_screen_next_page';

  // ── Home ──────────────────────────────────────────────────────────────────
  static const homeBottom = 'home_bottom';
  static const homeBottomNavTap = 'home_bottom_nav_tap';
  static const exitSheetAd = 'exit_sheet_ad';

  // ── Tracker & records ─────────────────────────────────────────────────────
  static const trackerMiddleAd = 'tracker_middle_ad';
  static const trackerAddTap = 'tracker_add_tap';
  static const trackerHistoryTap = 'tracker_history_tap';
  static const historyBottomAd = 'history_bottom_ad';
  static const recordBottomAd = 'record_bottom_ad';
  static const recordSaveAd = 'record_save_ad';
  static const targetRangeBottomAd = 'target_range_bottom_ad';

  // ── Info ──────────────────────────────────────────────────────────────────
  static const infoMiddleAd = 'info_middle_ad';
  static const infoItemTap = 'info_item_tap';
  static const articleDetailBottomAd = 'article_detail_bottom_ad';

  // ── Settings ──────────────────────────────────────────────────────────────
  static const settingsMiddleAd = 'settings_middle_ad';

  // ── Uninstall ─────────────────────────────────────────────────────────────
  static const uninstallRetentionNative = 'uninstall_retention_native';
  static const uninstallReasonNative = 'uninstall_reason_native';
  static const uninstallThankYouNative = 'uninstall_thank_you_native';

  /// Back buttons; each one is switched on in its `buttons` map, by
  /// `<screen>_back`.
  static const backHomeButtonAd = 'back_home_button_ad';

  /// Controlled by `ads_on_close` of the paywall flow, not by `ads_data`.
  static const paywallClose = 'paywall_close';

  static const _bottomOrTop = [AdPosition.bottom, AdPosition.top];
  static const _bottomFirst = [
    AdPosition.bottom,
    AdPosition.top,
    AdPosition.middle,
  ];
  static const _middleFirst = [
    AdPosition.middle,
    AdPosition.top,
    AdPosition.bottom,
  ];

  static const placements = <String, AdPlacement>{
    splashStart: AdPlacement('interstitial'),
    backgroundOpenApp: AdPlacement('app_open'),
    languageScreen: AdPlacement('native_large', _bottomOrTop),
    settingLanguage: AdPlacement('native_large', _bottomOrTop),
    onboarding1: AdPlacement('native_large', _bottomOrTop),
    onboarding1NextPage: AdPlacement('full_native'),
    onboarding2: AdPlacement('native_large', _bottomOrTop),
    onboarding2NextPage: AdPlacement('full_native'),
    onboarding3: AdPlacement('native_large', _bottomOrTop),
    onboarding3NextPage: AdPlacement('full_native'),
    unitScreen: AdPlacement('native_large', _bottomOrTop),
    unitScreenNextPage: AdPlacement('full_native'),
    homeBottom: AdPlacement('banner', _bottomOrTop),
    homeBottomNavTap: AdPlacement('interstitial'),
    exitSheetAd: AdPlacement('native_exit', [AdPosition.bottom]),
    trackerMiddleAd: AdPlacement('native_medium', _middleFirst),
    trackerAddTap: AdPlacement('interstitial'),
    trackerHistoryTap: AdPlacement('interstitial'),
    historyBottomAd: AdPlacement('native_small', _bottomOrTop),
    recordBottomAd: AdPlacement('native_small', _bottomOrTop),
    recordSaveAd: AdPlacement('interstitial'),
    targetRangeBottomAd: AdPlacement('native_medium', _middleFirst),
    infoMiddleAd: AdPlacement('native_medium', _middleFirst),
    infoItemTap: AdPlacement('interstitial'),
    articleDetailBottomAd: AdPlacement('native_medium', _bottomFirst),
    settingsMiddleAd: AdPlacement('native_small', _middleFirst),
    uninstallRetentionNative: AdPlacement('native_medium', _bottomOrTop),
    uninstallReasonNative: AdPlacement('native_medium', _bottomOrTop),
    uninstallThankYouNative: AdPlacement('native_large', _bottomOrTop),
    backHomeButtonAd: AdPlacement('interstitial'),
  };
}
