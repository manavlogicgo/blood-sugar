import 'remote_json.dart';

/// One plan of a `plans` list. Prices and periods are never in the JSON: they
/// come from Google Play through [productId].
class PaywallPlanConfig {
  const PaywallPlanConfig._(this._json, this.planId, this.productId);

  final Map<String, dynamic> _json;
  final String planId;

  /// `<plan_id>_pro` when the JSON has no `product_id`.
  final String productId;

  bool get enabled => _json.flag('enabled', true);
  bool get showBadge => _json.flag('show_badge', planId == 'yearly');

  /// The text written for [key].
  String? text(String key) => _json.textOrNull(key);

  static PaywallPlanConfig? parse(Object? item) {
    // A plain name, such as "yearly", is enough.
    final json = item is String
        ? {'plan_id': item}
        : item is Map
            ? Map<String, dynamic>.from(item)
            : const <String, dynamic>{};
    final id = json.textOrNull('plan_id')?.toLowerCase();
    if (id == null) return null;
    return PaywallPlanConfig._(
      json,
      id,
      json.textOrNull('product_id') ?? '${id}_pro',
    );
  }
}

/// Plans in the order they are shown, without the disabled ones.
class PaywallPlanList {
  const PaywallPlanList._(this.plans, this._default);

  factory PaywallPlanList._fromJson(
    Map<String, dynamic> json,
    String key,
  ) {
    List<PaywallPlanConfig> read(Object? list) {
      final seen = <String>{};
      return [
        if (list is List)
          for (final item in list)
            if (PaywallPlanConfig.parse(item) case final plan?
                when seen.add(plan.productId))
              plan,
      ];
    }

    return PaywallPlanList._(
      read(json[key]).where((plan) => plan.enabled).toList(),
      json.textOrNull('default_selected_plan')?.toLowerCase(),
    );
  }

  final List<PaywallPlanConfig> plans;
  final String? _default;

  /// The product to select out of [onSale]; null when that is empty.
  String? selectedOf(Iterable<PaywallPlanConfig> onSale) {
    for (final plan in onSale) {
      if (plan.planId == _default) return plan.productId;
    }
    return onSale.isEmpty ? null : onSale.first.productId;
  }
}

/// Remote Config `<source>_paywall_config_v1_0_1`: which plans, in what order,
/// and every text around them. The app has no texts of its own for these, so
/// without this value there is nothing to sell.
class PaywallConfig {
  PaywallConfig.fromJson(this._json)
    : main = PaywallPlanList._fromJson(_json, 'plans'),
      viewAll = PaywallPlanList._fromJson(
        _json.child('view_all'),
        'view_all_plans',
      );

  final Map<String, dynamic> _json;
  final PaywallPlanList main;

  /// The sheet behind the "View all plans" button.
  final PaywallPlanList viewAll;

  /// Only reported to Analytics, to compare two versions of this config.
  String get id => _json.textOrNull('paywall_id') ?? 'paywall1';

  bool get viewAllEnabled => _json.child('view_all').flag('enabled', true);

  /// Everything Google Play is asked about.
  Set<String> get productIds => {
    for (final plan in main.plans) plan.productId,
    if (viewAllEnabled)
      for (final plan in viewAll.plans) plan.productId,
  };

  String? text(String key) => _json.textOrNull(key);
  String? viewAllText(String key) => _json.child('view_all').textOrNull(key);

  List<String> get benefits => _json.texts('benefits');
}

/// Remote Config `<source>_offer_dialog_config_v1_0_1`. Off without a `plan`.
class OfferConfig {
  OfferConfig.fromJson(this._json)
    : enabled = _json.flag('enabled', true) &&
          _json['plan'] is Map &&
          _json.child('plan').flag('enabled', true),
      timerSeconds = _json.whole(
        'timer_duration_seconds',
        3600,
        min: 60,
        max: 86400,
      ),
      plan = PaywallPlanConfig.parse({
        'plan_id': 'yearly',
        for (final MapEntry(:key, :value) in _json.child('plan').entries)
          if (value is! String || value.trim().isNotEmpty) key: value,
      }) ??
          PaywallPlanConfig.parse('yearly')!;

  final Map<String, dynamic> _json;
  final bool enabled;
  final int timerSeconds;

  /// The product this dialog sells: weekly, monthly, yearly, lifetime or a new
  /// one, also when the paywall has it too or has it switched off.
  final PaywallPlanConfig plan;

  String? text(String key) => _json.textOrNull(key);

  /// There is room for four.
  List<String> get features => _json.texts('features').take(4).toList();
}
