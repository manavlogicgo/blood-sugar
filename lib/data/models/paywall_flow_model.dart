import 'premium_plan_model.dart';
import 'remote_json.dart';

/// What opened the paywall.
enum PaywallEntry { onboarding, reopen, inapp }

/// How the paywall behaves for one [PaywallEntry].
class PaywallFlow {
  const PaywallFlow({
    this.enabled = true,
    this.paywallType = 'paywall1',
    this.isHardPaywall = false,
    this.showCloseButton = true,
    this.closeButtonDelaySeconds = 2,
    this.blockSystemBack = false,
    this.adsOnClose = true,
    this.adsOnCloseFirstTime = false,
    this.adType = 'interstitial',
    this.openOfferOnClose = false,
    this.offerShowCloseButton = true,
    this.offerCloseButtonDelaySeconds = 2,
    this.closeRedirect = 'home',
  });

  /// Not used for [PaywallEntry.inapp]: the user asked for that one.
  final bool enabled;

  /// The app has one design, so this is only reported to Analytics.
  final String paywallType;

  /// The paywall cannot be closed without buying.
  final bool isHardPaywall;

  /// False hides the X. System back still works unless [blockSystemBack].
  final bool showCloseButton;
  final int closeButtonDelaySeconds;
  final bool blockSystemBack;
  final bool adsOnClose;

  /// Only [PaywallEntry.inapp]: one ad for the first close, even when
  /// [adsOnClose] is false.
  final bool adsOnCloseFirstTime;

  /// Full-screen type of the close ad: interstitial, app_open or full_native.
  final String adType;
  final bool openOfferOnClose;

  /// Without the X the offer still has its "No thanks" button.
  final bool offerShowCloseButton;
  final int offerCloseButtonDelaySeconds;

  /// `home` or `onboarding`. Only used for [PaywallEntry.reopen]: in-app goes
  /// back, and onboarding would only lead to the same paywall again.
  final String closeRedirect;

  factory PaywallFlow.fromJson(
    Map<String, dynamic> json,
    PaywallFlow fallback,
  ) => PaywallFlow(
    enabled: json.flag('enabled', fallback.enabled),
    paywallType: json.textOrNull('paywall_type') ?? fallback.paywallType,
    isHardPaywall: json.flag('is_hard_paywall', fallback.isHardPaywall),
    showCloseButton: json.flag('show_close_button', fallback.showCloseButton),
    closeButtonDelaySeconds: json.whole(
      'close_button_delay_seconds',
      fallback.closeButtonDelaySeconds,
      max: 30,
    ),
    blockSystemBack: json.flag('block_system_back', fallback.blockSystemBack),
    adsOnClose: json.flag('ads_on_close', fallback.adsOnClose),
    adsOnCloseFirstTime: json.flag(
      'ads_on_close_first_time',
      fallback.adsOnCloseFirstTime,
    ),
    adType: json.textOrNull('ad_type')?.toLowerCase() ?? fallback.adType,
    openOfferOnClose: json.flag(
      'open_special_offer_on_close',
      fallback.openOfferOnClose,
    ),
    offerShowCloseButton: json.flag(
      'special_offer_show_close_button',
      fallback.offerShowCloseButton,
    ),
    offerCloseButtonDelaySeconds: json.whole(
      'special_offer_close_button_delay_seconds',
      fallback.offerCloseButtonDelaySeconds,
      max: 30,
    ),
    closeRedirect:
        json.textOrNull('on_close_redirect')?.toLowerCase() ??
        fallback.closeRedirect,
  );
}

/// Remote Config `<source>_paywall_flow_v1_0_1`.
class PaywallFlowConfig {
  PaywallFlowConfig.fromJson(Map<String, dynamic> json)
    : _flows = {
        for (final MapEntry(key: entry, value: fallback) in _defaults.entries)
          entry: PaywallFlow.fromJson(
            json.child('${entry.name}_flow'),
            fallback,
          ),
      };

  static const _defaults = {
    PaywallEntry.onboarding: PaywallFlow(),
    PaywallEntry.reopen: PaywallFlow(),
    PaywallEntry.inapp: PaywallFlow(adsOnCloseFirstTime: true),
  };

  final Map<PaywallEntry, PaywallFlow> _flows;

  PaywallFlow operator [](PaywallEntry entry) => _flows[entry]!;
}

/// Remote Config `<source>_paywall_config_v1_0_1`: which plans, in what order.
/// Prices always come from Google Play.
class PaywallConfig {
  const PaywallConfig._(this.plans, this.defaultPlan);

  final List<PremiumPlanType> plans;
  final PremiumPlanType defaultPlan;

  static const _listed = {
    'yearly': PremiumPlanType.yearly,
    'monthly': PremiumPlanType.monthly,
    'lifetime': PremiumPlanType.lifetime,
  };

  factory PaywallConfig.fromJson(Map<String, dynamic> json) {
    final asked = json['plans'];
    final plans = <PremiumPlanType>{
      if (asked is List)
        for (final name in asked) ?_listed[name],
    }.toList();
    if (plans.isEmpty) plans.addAll(_listed.values);
    final selected = _listed[json['default_selected_plan']];
    return PaywallConfig._(
      plans,
      plans.contains(selected) ? selected! : plans.first,
    );
  }
}

/// Remote Config `<source>_offer_dialog_config_v1_0_1`.
class OfferConfig {
  OfferConfig.fromJson(Map<String, dynamic> json)
    : enabled = json.flag('enabled', true),
      timerSeconds = json.whole(
        'timer_duration_seconds',
        3600,
        min: 60,
        max: 86400,
      );

  final bool enabled;
  final int timerSeconds;
}
