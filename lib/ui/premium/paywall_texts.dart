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
  'interruption': Icons.bolt_rounded,
  'clean': Icons.auto_awesome_rounded,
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

/// `1 day` or `3 days`.
String periodCountText(PlanPeriod period) =>
    period.count == 1 ? '1 ${periodText(period)}' : periodText(period);

/// `3 days`, `1st week`, or `first 3 months`.
String introPeriodText(PlanPeriod period) => switch (period) {
  PlanPeriod(unit: PeriodUnit.day) => periodText(period),
  PlanPeriod(count: 1) => '1st ${periodText(period)}',
  _ => 'first ${periodText(period)}',
};

/// What `{name}` in a text about [plan] stands for; empty when it has none, or
/// without an answer from Google Play.
Map<String, String> planValues(PremiumPlanModel? plan, {int percent = 0}) => {
  if (plan == null)
    for (final name in const [
      'price_per_month',
      'price',
      'period',
      'intro_price',
      'intro_period',
      'trial_days',
      'trial',
      'percent',
    ])
      name: ''
  else ...{
    'price_per_month': plan.pricePerMonth,
    'price': plan.price,
    'period': plan.period == null ? '' : periodText(plan.period!),
    'intro_price': plan.intro?.price ?? '',
    'intro_period': plan.intro == null
        ? ''
        : introPeriodText(plan.intro!.period),
    'trial_days': '${plan.trialDays}',
    'trial': plan.trialDays == 0
        ? ''
        : periodCountText(PlanPeriod(plan.trialDays, PeriodUnit.day)),
    'percent': '$percent',
  },
};

/// What a plan says, on the paywall and in the offer.
/// A saving is shown against [comparedTo]. Without a plan from Google Play every
/// text is still shown, with nothing where a value of Google Play goes.
class PlanCardTexts {
  PlanCardTexts(this._config, this._plan, [PremiumPlanModel? comparedTo])
    : _percent = _plan?.percentOff(comparedTo) ?? 0;

  final PaywallPlanConfig _config;
  final PremiumPlanModel? _plan;
  final int _percent;

  bool get _hasTrial => (_plan?.trialDays ?? 0) > 0;
  bool get _hasIntro => _plan?.intro != null;

  /// Empty when it needs something this plan does not have, such as the
  /// `{period}` of a lifetime plan.
  String _text(String key) {
    final text = _config.text(key);
    final values = planValues(_plan, percent: _percent);
    if (_plan == null) return _withoutValues(text ?? '', values.keys);
    final incomplete = values.entries.any(
      (value) => value.value.isEmpty && (text ?? '').contains('{${value.key}}'),
    );
    return incomplete ? '' : remoteText(text, values);
  }

  /// `{price}/{period}. Auto-renews.` becomes `Auto-renews.`, and
  /// `SAVE {percent}%` becomes `SAVE`.
  static String _withoutValues(String text, Iterable<String> names) {
    final value = RegExp('/?\\{(?:${names.join('|')})\\}%?');
    if (!value.hasMatch(text)) return text;
    return text
        .replaceAll(value, '')
        .replaceAll(RegExp(r' {2,}'), ' ')
        .replaceAllMapped(RegExp(r' ([.,;:!?])'), (match) => match[1]!)
        .replaceFirst(RegExp(r'^[\s.,;:/-]+'), '')
        .trim();
  }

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
  String get price => _plan?.intro?.price ?? _plan?.price ?? '';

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
    if (_plan != null && _percent == 0 && text.contains('{percent}')) {
      return null;
    }
    final badge = _text('badge_text');
    return badge.isEmpty ? null : badge;
  }
}
