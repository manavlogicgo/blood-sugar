import '../../data/models/firebase_ad_config_model.dart';
import '../../utils/pref_service.dart';
import '../remote_config_service.dart';
import 'ad_format.dart';
import 'ad_label_key.dart';
import 'ad_services.dart';

/// When an interstitial may show. Rules with the same [key] share one counter.
typedef InterRules = ({
  String key,
  bool timerMode,
  int clicks,
  int gapSeconds,
});

/// One ad to try on a full-screen placement.
typedef AdStep = ({AdFormat format, List<String> unitIds});

/// Answers questions about a placement from Remote Config and the defaults.
class ADHelper {
  ADHelper._();

  static FirebaseAdConfigModel get _config => RemoteConfigService.ads;

  static AdsDatum? _datum(String adLabel) => _config.adsData[adLabel];

  static String adType(String adLabel) =>
      (_datum(adLabel)?.adsType ??
              ADLabelKey.placements[adLabel]?.type ??
              'interstitial')
          .toLowerCase();

  static AdFormat formatOf(String adLabel) => AdFormat.parse(adType(adLabel));

  static NativeAdVariant nativeVariant(String adLabel) =>
      // `layout` can also be a banner size, which says nothing here.
      NativeAdVariant.tryParse(_datum(adLabel)?.layout) ??
      NativeAdVariant.tryParse(adType(adLabel)) ??
      NativeAdVariant.small;

  /// `standard`, `large`, `medium_rectangle`, `collapsible` or `adaptive`.
  static String bannerType(String adLabel) {
    final type = adType(adLabel);
    if (type.contains('collapsible')) return 'collapsible';
    return _datum(adLabel)?.layout?.toLowerCase() ?? 'adaptive';
  }

  static AdPosition? positionOf(String adLabel) {
    final positions = ADLabelKey.placements[adLabel]?.positions ?? const [];
    final asked =
        AdPosition.values.asNameMap()[_datum(adLabel)?.position?.toLowerCase()];
    return positions.contains(asked) ? asked : positions.firstOrNull;
  }

  static bool _enabled(AdsDatum? datum) =>
      datum?.enabledFor(firstTime: PrefService.isFirstTimeAdUser) ?? true;

  /// Whether [adLabel] itself is on. Full-screen placements may still have a
  /// fallback, see [fullScreenSteps].
  static bool isAdEnable(String adLabel) =>
      ADService.canShowAds && _enabled(_datum(adLabel));

  /// The main ad of a full-screen placement and its fallbacks, in order.
  static List<AdStep> fullScreenSteps(String adLabel) {
    if (!ADService.canShowAds) return const [];
    final datum = _datum(adLabel);
    final steps = <AdFormat, List<String>>{
      if (_enabled(datum)) formatOf(adLabel): adUnitIds(adLabel),
    };
    for (final fallback in datum?.fallbacks ?? const <AdsDatum>[]) {
      final type = fallback.adsType;
      if (type == null || !_enabled(fallback)) continue;
      final format = AdFormat.parse(type);
      steps.putIfAbsent(
        format,
        () => fallback.adUnitIds.isNotEmpty
            ? fallback.adUnitIds
            : _listFor(adLabel, format),
      );
    }
    return [
      for (final MapEntry(key: format, value: ids) in steps.entries)
        if (format != AdFormat.banner) (format: format, unitIds: ids),
    ];
  }

  /// Unit IDs to try, in order: the placement's own, else the shared list.
  static List<String> adUnitIds(String adLabel) {
    final own = _datum(adLabel)?.adUnitIds ?? const [];
    return own.isNotEmpty ? own : _listFor(adLabel, formatOf(adLabel));
  }

  static List<String> _listFor(String adLabel, AdFormat format) {
    List<String> firstOf(List<String> special, List<String> general) =>
        special.isNotEmpty ? special : general;

    final config = _config;
    final splash = adLabel == ADLabelKey.splashStart;
    return switch (format) {
      AdFormat.banner => config.bannerAdList,
      AdFormat.interstitial =>
        firstOf(splash ? config.splashInterList : const [], config.interAdList),
      AdFormat.appOpen => firstOf(
          splash ? config.splashOpenAppAdList : const [],
          config.openAppAdList,
        ),
      AdFormat.native => firstOf(
          splash
              ? config.splashNativeAdList
              : adLabel.contains('language')
                  ? config.languageNativeList
                  : adLabel.contains('onboarding') ||
                          adLabel.startsWith(ADLabelKey.unitScreen)
                      ? config.onboardingNativeList
                      : const [],
          config.nativeAdList,
        ),
    };
  }

  /// How long to wait for the unit at [index] of a full-screen placement.
  static Duration loadTimeout(String adLabel, AdFormat format, int index) {
    if (format == AdFormat.native) return const Duration(seconds: 6);
    if (format == AdFormat.appOpen) return const Duration(seconds: 8);
    final timeouts = _config.splashInterTimeoutsSec;
    return Duration(
      seconds: adLabel == ADLabelKey.splashStart && index < timeouts.length
          ? timeouts[index]
          : 10,
    );
  }

  // ── Interstitial rules ────────────────────────────────────────────────────

  static bool isForceAd(String adLabel) => _datum(adLabel)?.forceAd ?? false;

  static InterRules interRules(String adLabel) {
    final own = _datum(adLabel);
    final hasOwn = own?.isInterTimer != null ||
        own?.userClickCounter != null ||
        own?.interstitialMinGapSeconds != null;
    return (
      key: hasOwn ? adLabel : '',
      timerMode: own?.isInterTimer ?? _config.isInterTimer,
      clicks: own?.userClickCounter ?? _config.userClickCounter,
      gapSeconds:
          own?.interstitialMinGapSeconds ?? _config.interstitialMinGapSeconds,
    );
  }

  /// Type of the ad on the screen's main button, or null when it is off.
  static AdFormat? ctaForceFormat(String adLabel) {
    final datum = _datum(adLabel);
    if (!ADService.canShowAds || datum == null || !datum.ctaForceAd) {
      return null;
    }
    return AdFormat.parse(datum.ctaForceAdType.toLowerCase());
  }

  static AdStep stepFor(String adLabel, AdFormat format) =>
      (format: format, unitIds: _listFor(adLabel, format));

  static AdButtonRule? backButtonRule(String buttonKey) =>
      _datum(ADLabelKey.backHomeButtonAd)?.buttons[buttonKey];

  // ── Refresh ───────────────────────────────────────────────────────────────

  /// Null when the placement does not refresh by itself.
  static Duration? refreshInterval(String adLabel) {
    final datum = _datum(adLabel);
    if (!_config.nativeAutoRefresh || datum?.autoRefresh == false) return null;
    return Duration(seconds: datum?.refreshIntervalSec ?? 30);
  }

  static bool refreshAfterClick(String adLabel) =>
      _config.refreshOnClick && (_datum(adLabel)?.refreshOnClick ?? true);
}
