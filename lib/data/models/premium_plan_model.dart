import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:intl/intl.dart';

enum PeriodUnit { day, week, month, year }

/// A length of time from Google Play, such as one month or three days.
class PlanPeriod {
  const PlanPeriod(this.count, this.unit);

  final int count;
  final PeriodUnit unit;

  /// Reads the ISO 8601 text Google Play uses (`P1M`, `P3D`, `P4W2D`), taken
  /// [cycles] times. Null when it is not a period.
  static PlanPeriod? parse(String iso, {int cycles = 1}) {
    final match = RegExp(
      r'^P(?:(\d+)Y)?(?:(\d+)M)?(?:(\d+)W)?(?:(\d+)D)?$',
    ).firstMatch(iso);
    if (match == null) return null;
    final parts = [
      for (final (index, unit) in const [
        PeriodUnit.year,
        PeriodUnit.month,
        PeriodUnit.week,
        PeriodUnit.day,
      ].indexed)
        if (int.tryParse(match[index + 1] ?? '') case final count?
            when count > 0)
          PlanPeriod(count * (cycles < 1 ? 1 : cycles), unit),
    ];
    if (parts.isEmpty) return null;
    if (parts.length == 1) return parts.first;
    return PlanPeriod(
      parts.fold(0, (sum, part) => sum + part.days),
      PeriodUnit.day,
    );
  }

  int get days =>
      count *
      switch (unit) {
        PeriodUnit.day => 1,
        PeriodUnit.week => 7,
        PeriodUnit.month => 30,
        PeriodUnit.year => 365,
      };

  double get months => switch (unit) {
    PeriodUnit.day => count * 12 / 365,
    PeriodUnit.week => count * 12 / 52,
    PeriodUnit.month => count.toDouble(),
    PeriodUnit.year => count * 12,
  };

  @override
  bool operator ==(Object other) =>
      other is PlanPeriod && other.count == count && other.unit == unit;

  @override
  int get hashCode => Object.hash(count, unit);

  @override
  String toString() => '$count ${unit.name}';
}

/// A lower price Google Play gives this user for the first [period].
typedef IntroOffer = ({String price, double rawPrice, PlanPeriod period});

/// A product as Google Play sells it to this user. Every price and period
/// comes from there; the app has none of its own.
class PremiumPlanModel {
  const PremiumPlanModel({
    required this.product,
    required this.price,
    required this.rawPrice,
    required this.currencyCode,
    this.period,
    this.trialDays = 0,
    this.intro,
  });

  /// What is bought, including the trial or intro offer when there is one.
  final ProductDetails product;

  /// The price that is paid in the end, after any trial or intro offer.
  /// Localized exactly as Google Play returned it.
  final String price;
  final double rawPrice;
  final String currencyCode;

  /// Null for a one-time product.
  final PlanPeriod? period;

  /// 0 without a free trial for this user.
  final int trialDays;
  final IntroOffer? intro;

  String get productId => product.id;

  /// What the user pays on the day of buying.
  double get firstPayment =>
      trialDays > 0 ? 0 : intro?.rawPrice ?? rawPrice;

  double? get _rawPerMonth =>
      period == null ? null : rawPrice / period!.months;

  /// Empty for a one-time product.
  String get pricePerMonth => switch (_rawPerMonth) {
    null => '',
    final amount => NumberFormat.simpleCurrency(
      name: currencyCode,
    ).format(amount),
  };

  /// Whole percent saved for the same time against [other]; 0 when it is not
  /// cheaper or cannot be compared.
  int percentOff(PremiumPlanModel? other) {
    final mine = _rawPerMonth;
    final full = other?._rawPerMonth;
    if (mine == null || full == null || full <= 0 || mine >= full) return 0;
    if (currencyCode != other!.currencyCode) return 0;
    return ((1 - mine / full) * 100).floor();
  }
}
