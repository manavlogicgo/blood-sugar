import 'remote_json.dart';

/// Remote Config `<source>_ads_v1_0_1`. Ads stay off until `show_ads` is true.
class FirebaseAdConfigModel {
  FirebaseAdConfigModel.fromJson(Map<String, dynamic> json)
      : showAds = json.flag('show_ads', false),
        firstTimeUserOpenCount =
            json.whole('first_time_user_open_count', 1, max: 1000),
        isInterTimer = json.flag('is_inter_timer', false),
        userClickCounter =
            json.whole('user_click_counter', 5, min: 1, max: 1000),
        interstitialMinGapSeconds =
            json.whole('interstitial_min_gap_seconds', 30, max: 86400),
        interstitialSessionCap =
            json.whole('interstitial_session_cap', 0, max: 1000),
        interstitialDailyCap =
            json.whole('interstitial_daily_cap', 0, max: 1000),
        nativeAutoRefresh = json.flag('native_auto_refresh', true),
        refreshOnClick = json.flag('native_refresh_on_click_enabled', true),
        splashInterTimeoutsSec = [
          if (json['splash_inter_timeouts_sec'] case final List<dynamic> list)
            for (final item in list.whereType<num>()) item.toInt().clamp(1, 60),
        ],
        // Google's official test units until real ones are set.
        interAdList = json.texts('inter_ad_list', const [_testInterstitial]),
        openAppAdList = json.texts('open_app_ad_list', const [_testAppOpen]),
        nativeAdList = json.texts('native_ad_list', const [_testNative]),
        bannerAdList = json.texts('banner_ad_list', const [_testBanner]),
        splashInterList = json.texts('splash_inter_list'),
        splashOpenAppAdList = json.texts('splash_open_app_ad_list'),
        splashNativeAdList = json.texts('splash_native_ad_list'),
        languageNativeList = json.texts('language_native_list'),
        onboardingNativeList = json.texts('onboarding_native_list'),
        adsData = _placements(json.child('ads_data'));

  static const _testInterstitial = 'ca-app-pub-3940256099942544/1033173712';
  static const _testAppOpen = 'ca-app-pub-3940256099942544/9257395921';
  static const _testNative = 'ca-app-pub-3940256099942544/2247696110';
  static const _testBanner = 'ca-app-pub-3940256099942544/6300978111';

  /// A placement can hold the one that follows it as `next_page`.
  static Map<String, AdsDatum> _placements(Map<String, dynamic> json) => {
        for (final label in json.keys) ...{
          label: AdsDatum.fromJson(json.child(label)),
          if (json.child(label).child('next_page') case final next
              when next.isNotEmpty)
            '${label}_next_page': AdsDatum.fromJson(next),
        },
      };

  final bool showAds;
  final int firstTimeUserOpenCount;

  /// True: only the time gap counts. False: every n-th tap, after the gap.
  final bool isInterTimer;
  final int userClickCounter;
  final int interstitialMinGapSeconds;

  /// Most interstitials per app start / per day. 0 is no limit.
  final int interstitialSessionCap;
  final int interstitialDailyCap;

  final bool nativeAutoRefresh;
  final bool refreshOnClick;
  final List<int> splashInterTimeoutsSec;

  /// Unit IDs are tried in order until one has an ad.
  final List<String> interAdList;
  final List<String> openAppAdList;
  final List<String> nativeAdList;
  final List<String> bannerAdList;

  /// Empty means the general list above.
  final List<String> splashInterList;
  final List<String> splashOpenAppAdList;
  final List<String> splashNativeAdList;
  final List<String> languageNativeList;
  final List<String> onboardingNativeList;

  /// By `ADLabelKey`.
  final Map<String, AdsDatum> adsData;
}

/// Settings of one placement. Null means the default applies.
class AdsDatum {
  AdsDatum.fromJson(Map<String, dynamic> json)
      : adsType = json.textOrNull('adsType') ?? json.textOrNull('ads_type'),
        layout = json.textOrNull('layout'),
        position = json.textOrNull('position'),
        enableFirstTime =
            _isOn(json) && json.flag('enable_ads_first_time', true),
        enableReturning =
            _isOn(json) && json.flag('enable_ads_returning', true),
        priority = json.whole('priority', 1, max: 100),
        adUnitIds = [
          ...json.texts('ad_unit_list'),
          ?json.textOrNull('ad_unit_id'),
        ],
        fallbacks = [
          if (json['fallbacks'] case final List<dynamic> list)
            for (final item in list.whereType<Map<dynamic, dynamic>>())
              AdsDatum.fromJson(Map<String, dynamic>.from(item)),
        ]..sort((a, b) => a.priority.compareTo(b.priority)),
        autoRefresh = json.flag('auto_refresh', true),
        refreshIntervalSec =
            json.whole('refresh_interval_sec', 30, min: 15, max: 3600),
        refreshOnClick = json.flag('click_after_refresh_enable', true),
        forceAd = json.flag('force_ad', false),
        isInterTimer = json.flagOrNull('is_inter_timer'),
        userClickCounter = json.wholeOrNull('user_click_counter'),
        interstitialMinGapSeconds =
            json.wholeOrNull('interstitial_min_gap_seconds'),
        ctaForceAd = json.flag('cta_force_ad', false),
        ctaForceAdType = json.textOrNull('cta_force_ad_type') ?? 'interstitial',
        buttons = {
          for (final key in json.child('buttons').keys)
            key: AdButtonRule.fromJson(json.child('buttons').child(key)),
        };

  /// Any of these set to false turns the ad off for everyone. A fallback has
  /// `enable`, a next page has `enabled`.
  static bool _isOn(Map<String, dynamic> json) =>
      json.flag('enable', true) &&
      json.flag('enabled', true) &&
      json.flag('enable_ads', true);

  final String? adsType;

  /// Native design, when it should differ from [adsType].
  final String? layout;

  /// `top`, `middle` or `bottom`, if the screen supports it.
  final String? position;
  final bool enableFirstTime;
  final bool enableReturning;
  final int priority;
  final List<String> adUnitIds;

  /// Full-screen placements: tried in order when the main type has no ad.
  final List<AdsDatum> fallbacks;

  final bool autoRefresh;
  final int refreshIntervalSec;
  final bool refreshOnClick;

  /// Shows on every tap, without counter, gap and caps.
  final bool forceAd;

  /// When any of these is set, the placement counts its own taps and time.
  final bool? isInterTimer;
  final int? userClickCounter;
  final int? interstitialMinGapSeconds;

  /// Full-screen ad on the main button of a language / onboarding screen.
  final bool ctaForceAd;
  final String ctaForceAdType;

  /// Only `back_home_button_ad`. A button that is not listed has no ad.
  final Map<String, AdButtonRule> buttons;

  bool enabledFor({required bool firstTime}) =>
      firstTime ? enableFirstTime : enableReturning;
}

class AdButtonRule {
  AdButtonRule.fromJson(Map<String, dynamic> json)
      : enable = json.flag('enable', true),
        forceAd = json.flag('force_ad', false);

  final bool enable;
  final bool forceAd;
}
