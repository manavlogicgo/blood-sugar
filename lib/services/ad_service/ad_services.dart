import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../constant/app_strings.dart';
import '../../constant/font_sizes.dart';
import '../../theme/app_colors.dart';
import '../../utils/pref_service.dart';
import '../connectivity_service.dart';
import '../log_event_manager.dart';
import '../marketing/meta_service.dart';
import '../remote_config_service.dart';
import 'ad_format.dart';
import 'ad_helper.dart';
import 'ad_label_key.dart';
import 'ad_managers/ad_manager_app_open.dart';
import 'ad_managers/ad_manager_interstitial.dart';
import 'ad_managers/ad_manager_native.dart';
import 'ad_managers/full_screen_ad_manager.dart';
import 'ad_shimmer.dart';
import 'ads_logger.dart';
import 'consent_service.dart';

/// Decides when full-screen ads show. Banner and native ads inside a screen
/// are `DynamicAdWidget`.
///
/// Every method completes after the ad is closed, or at once without an ad, so
/// callers can simply continue afterwards.
class ADService {
  ADService._();

  static final _interstitial = AdManagerInterstitial();
  static final _appOpen = AdManagerAppOpen();

  static bool get _isFreeUser =>
      defaultTargetPlatform == TargetPlatform.android &&
      !PrefService.getBool(PrefService.isPremium);

  static bool get _wanted =>
      _isFreeUser && RemoteConfigService.ads.showAds;

  static bool get canShowAds => _wanted && ConsentService.canRequestAds;

  /// Asks for consent, for ads and for Meta, and starts the ads SDK. Premium
  /// users are not asked.
  static Future<void> init() async {
    if (_isFreeUser) await ConsentService.gather();
    unawaited(MetaService.start());
    if (!_wanted) {
      AdsLogger.log('Off: show_ads is false, or premium');
      return;
    }
    await _startSdk();
  }

  static bool _sdkStarted = false;

  /// Only after consent: the SDK may read data of the device.
  static Future<void> _startSdk() async {
    if (_sdkStarted || !canShowAds) return;
    _sdkStarted = true;
    try {
      await MobileAds.instance.initialize();
    } catch (e) {
      AdsLogger.log('SDK did not start: $e');
    }
    _appOpen.startWatching();
  }

  /// The consent message again, from Settings. Someone who allows ads only now
  /// gets them without a restart.
  static Future<void> showPrivacyOptions() async {
    suppressBackgroundOpenAdFor(const Duration(minutes: 10));
    await ConsentService.showPrivacyOptions();
    suppressBackgroundOpenAdFor(const Duration(seconds: 2));
    unawaited(MetaService.start());
    await _startSdk();
  }

  /// Frees the loaded ads when the user becomes premium.
  static void disposeAds() {
    _interstitial.dispose();
    _appOpen.dispose();
  }

  // ── State ─────────────────────────────────────────────────────────────────

  static bool _fullScreenAdShowing = false;
  static bool get isFullScreenAdShowing => _fullScreenAdShowing;
  static DateTime? _fullScreenAdClosedAt;

  static void setFullScreenAdShowing(bool showing) {
    _fullScreenAdShowing = showing;
    if (!showing) _fullScreenAdClosedAt = DateTime.now();
  }

  static bool get isFullScreenAdCooldownActive {
    final closedAt = _fullScreenAdClosedAt;
    return closedAt != null &&
        DateTime.now().difference(closedAt) < const Duration(seconds: 5);
  }

  static DateTime? _suppressOpenAdUntil;

  /// Call before leaving the app on purpose (link, share, review): no app open
  /// ad on the next return.
  static void suppressBackgroundOpenAdFor([
    Duration duration = const Duration(seconds: 45),
  ]) =>
      _suppressOpenAdUntil = DateTime.now().add(duration);

  static bool get isBackgroundOpenAdSuppressed =>
      _suppressOpenAdUntil?.isAfter(DateTime.now()) ?? false;

  static void clearBackgroundOpenAdSuppression() => _suppressOpenAdUntil = null;

  // ── Placements ────────────────────────────────────────────────────────────

  static Future<void> showSplashAd() async {
    await _showFullScreen(
      ADLabelKey.splashStart,
      ADHelper.fullScreenSteps(ADLabelKey.splashStart),
      showLoader: false,
    );
  }

  /// Ad on a tap, if the click counter, gap and caps allow it.
  static Future<void> showInterstitial(
    String adLabel, {
    bool? force,
    VoidCallback? onComplete,
  }) async {
    final steps = ADHelper.fullScreenSteps(adLabel);
    if (steps.isNotEmpty &&
        ((force ?? ADHelper.isForceAd(adLabel)) || _rulesAllow(adLabel))) {
      await _showFullScreen(adLabel, steps);
    }
    onComplete?.call();
  }

  /// Ad between two steps, such as onboarding pages: no click counter.
  static Future<bool> showActionAd(String adLabel) async {
    final steps = ADHelper.fullScreenSteps(adLabel);
    if (steps.isEmpty) return false;
    if (!ADHelper.isForceAd(adLabel) &&
        (!_gapIsOver(ADHelper.interRules(adLabel)) || _capReached)) {
      return false;
    }
    return _showFullScreen(adLabel, steps);
  }

  /// `cta_force_ad`: ad on the main button of a screen, independent of the
  /// banner / native ad of the same placement.
  static Future<bool> showCtaForceAd(String adLabel) async {
    final format = ADHelper.ctaForceFormat(adLabel);
    if (format == null) return false;
    return _showFullScreen(adLabel, [ADHelper.stepFor(adLabel, format)]);
  }

  /// Switched on by `ads_on_close` of the paywall flow; [type] is its
  /// `ad_type`. True when an ad was shown.
  static Future<bool> showPaywallCloseAd(String type) {
    final asked = AdFormat.parse(type);
    // A banner cannot fill the screen.
    final format = asked == AdFormat.banner ? AdFormat.interstitial : asked;
    return _showFullScreen(
      ADLabelKey.paywallClose,
      [ADHelper.stepFor(ADLabelKey.paywallClose, format)],
    );
  }

  static bool hasBackButtonAd(String buttonKey) =>
      canShowAds && (ADHelper.backButtonRule(buttonKey)?.enable ?? false);

  /// [buttonKey] is `<screen>_back`, see `back_home_button_ad`.
  static Future<void> showBackButtonAd(String buttonKey) async {
    final rule = ADHelper.backButtonRule(buttonKey);
    if (rule == null || !rule.enable) return;
    LogEventManager.adButtonKey = buttonKey;
    // `force_ad` of the button, or of the whole placement.
    await showInterstitial(
      ADLabelKey.backHomeButtonAd,
      force: rule.forceAd ? true : null,
    );
    LogEventManager.adButtonKey = null;
  }

  // ── Rules ─────────────────────────────────────────────────────────────────

  static final _clicks = <String, int>{};
  static final _lastShown = <String, DateTime>{};
  static int _shownThisSession = 0;

  static bool _rulesAllow(String adLabel) {
    final rules = ADHelper.interRules(adLabel);
    final clicks = (_clicks[rules.key] ?? 0) + 1;
    // Goes back to 0 only when an ad is shown, so a tap that was too early is
    // not lost.
    _clicks[rules.key] = clicks;
    final enoughClicks = rules.timerMode || clicks >= rules.clicks;
    final allowed = enoughClicks && _gapIsOver(rules) && !_capReached;
    AdsLogger.log('$adLabel tap $clicks/${rules.clicks}, show: $allowed');
    return allowed;
  }

  static bool _gapIsOver(InterRules rules) {
    final last = _lastShown[rules.key];
    return last == null ||
        DateTime.now().difference(last).inSeconds >= rules.gapSeconds;
  }

  static String get _today => DateTime.now().toIso8601String().substring(0, 10);

  static int get _shownToday =>
      PrefService.getString(PrefService.interDailyDate) == _today
          ? PrefService.getInt(PrefService.interDailyCount)
          : 0;

  static bool get _capReached {
    final config = RemoteConfigService.ads;
    bool reached(int cap, int shown) => cap > 0 && shown >= cap;
    return reached(config.interstitialSessionCap, _shownThisSession) ||
        reached(config.interstitialDailyCap, _shownToday);
  }

  static void _countShown(String adLabel, AdFormat format) {
    final key = ADHelper.interRules(adLabel).key;
    _clicks[key] = 0;
    _lastShown[key] = _lastShown[''] = DateTime.now();
    if (format != AdFormat.interstitial) return;
    _shownThisSession++;
    final today = _shownToday + 1;
    PrefService.setValue(PrefService.interDailyDate, _today);
    PrefService.setValue(PrefService.interDailyCount, today);
  }

  @visibleForTesting
  static void resetForTest() {
    disposeAds();
    _sdkStarted = false;
    _suppressOpenAdUntil = null;
    _clicks.clear();
    _lastShown.clear();
    _shownThisSession = 0;
    _busy = false;
    _fullScreenAdShowing = false;
    _fullScreenAdClosedAt = null;
  }

  // ── Showing ───────────────────────────────────────────────────────────────

  static bool _busy = false;

  /// Tries [steps] in order until one ad was shown.
  static Future<bool> _showFullScreen(
    String adLabel,
    List<AdStep> steps, {
    bool showLoader = true,
  }) async {
    if (!canShowAds ||
        _busy ||
        _fullScreenAdShowing ||
        !ConnectivityService.isOnline.value) {
      return false;
    }
    _busy = true;
    final hideLoader = showLoader
        ? _showLoader(
            fullNative: steps.firstOrNull?.format == AdFormat.native,
          )
        : () {};
    try {
      for (final (:format, :unitIds) in steps) {
        if (!canShowAds) return false;
        final FullScreenAdManager<AdWithoutView> manager =
            format == AdFormat.appOpen ? _appOpen : _interstitial;
        final shown = format == AdFormat.native
            ? await AdManagerNative.showFullScreen(
                adLabel,
                unitIds,
                onShowed: hideLoader,
              )
            : await manager.load(adLabel, unitIds) &&
                await manager.show(adLabel, onShowed: hideLoader);
        if (shown) {
          _countShown(adLabel, format);
          return true;
        }
      }
      return false;
    } finally {
      hideLoader();
      _busy = false;
    }
  }

  /// Blocks taps while an ad loads. Returns the function that removes it.
  /// [fullNative] already looks like the ad screen that follows.
  static VoidCallback _showLoader({required bool fullNative}) {
    final navigator = Get.key.currentState;
    if (navigator == null) return () {};
    final route = DialogRoute<void>(
      context: navigator.context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: fullNative
            ? const FullNativeAdShimmer()
            : const _AdLoadingCard(),
      ),
    );
    unawaited(navigator.push(route));
    return () {
      if (route.isActive) navigator.removeRoute(route);
    };
  }
}

class _AdLoadingCard extends StatelessWidget {
  const _AdLoadingCard();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  color: AppColors.accent,
                  strokeWidth: 3,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                AppStrings.loadingAd.tr,
                style: TextStyle(
                  color: AppColors.primaryText,
                  fontSize: FontSizes.text14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
