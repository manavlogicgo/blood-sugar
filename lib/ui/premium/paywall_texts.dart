import 'package:flutter/material.dart';

import '../../data/models/paywall_config_model.dart';
import '../../data/models/premium_plan_model.dart';
import '../../localization/app_translations.dart';

/// Every text of the paywall and the offer comes from Remote Config and is
/// shown as written there, in every language of the app. A missing one is
/// empty. `{name}` is replaced by [values].
String remoteText(String? text, [Map<String, String> values = const {}]) =>
    (text ?? '').replaceAllMapped(
      RegExp(r'\{(\w+)\}'),
      (match) => values[match[1]] ?? match[0]!,
    );

/// What the app itself reports, such as "Please wait..." or that Google Play
/// is not available. Not translated either, to match the rest.
String paywallStatus(String key) => AppTranslations.englishOf(key);

/// English is written from left to right, also when the app is in Arabic.
class PaywallDirection extends StatelessWidget {
  const PaywallDirection({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Directionality(textDirection: TextDirection.ltr, child: child);
}

const _featureIcons = {
  'no ads': Icons.block_rounded,
  'export': Icons.file_download_outlined,
  'share': Icons.share_rounded,
  'cancel': Icons.event_available_rounded,
};

/// Icon for a feature by the words in its text; a check mark for others.
IconData featureIcon(String text) {
  final lower = text.toLowerCase();
  for (final MapEntry(key: word, value: icon) in _featureIcons.entries) {
    if (lower.contains(word)) return icon;
  }
  return Icons.check_rounded;
}

/// `week`, `month`, `year`, or `3 months`.
String periodText(PlanPeriod period) => period.count == 1
    ? period.unit.name
    : '${period.count} ${period.unit.name}s';

/// `3 days`, `1st week`, or `first 3 months`.
String introPeriodText(PlanPeriod period) => switch (period) {
  PlanPeriod(unit: PeriodUnit.day) => periodText(period),
  PlanPeriod(count: 1) => '1st ${periodText(period)}',
  _ => 'first ${periodText(period)}',
};

Map<String, String> _values(PremiumPlanModel plan, {int percent = 0}) => {
  'price_per_month': plan.pricePerMonth,
  'price': plan.price,
  'period': plan.period == null ? '' : periodText(plan.period!),
  'intro_price': plan.intro?.price ?? '',
  'intro_period': plan.intro == null ? '' : introPeriodText(plan.intro!.period),
  'trial_days': '${plan.trialDays}',
  'percent': '$percent',
};

/// What a plan says, on the paywall and in the offer.
/// A saving is shown against [comparedTo].
class PlanCardTexts {
  PlanCardTexts(this._config, this._plan, [PremiumPlanModel? comparedTo])
    : _percent = _plan.percentOff(comparedTo);

  final PaywallPlanConfig _config;
  final PremiumPlanModel _plan;
  final int _percent;

  bool get _hasTrial => _plan.trialDays > 0;
  bool get _hasIntro => _plan.intro != null;

  String _text(String key) =>
      remoteText(_config.text(key), _values(_plan, percent: _percent));

  /// The text that fits what Google Play offers this user.
  String _byOffer({
    required String trial,
    required String intro,
    required String normal,
  }) => _text(
    _hasTrial
        ? trial
        : _hasIntro
        ? intro
        : normal,
  );

  String get title => _text('plan_title');

  /// The amount in large text.
  String get price => _plan.intro?.price ?? _plan.price;

  /// Follows [price], such as `/month`.
  String get priceNote => _byOffer(
    trial: 'trial_pricing_subtext',
    intro: 'intro_pricing_subtext',
    normal: 'pricing_subtext',
  );

  String get description => _byOffer(
    trial: 'trial_plan_subtitle',
    intro: 'intro_plan_subtitle',
    normal: 'plan_subtitle',
  );

  /// Price and renewal terms, shown next to every buy button.
  String get terms => _text('footer_text');

  String get button => _text('cta_button_text');

  /// Null hides the badge, also when it would claim a saving of 0%.
  String? get badge {
    final text = _config.text('badge_text');
    if (!_config.showBadge || text == null) return null;
    if (_percent == 0 && text.contains('{percent}')) return null;
    return _text('badge_text');
  }
}
