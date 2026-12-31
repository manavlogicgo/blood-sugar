import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:intl/intl.dart';

/// Product IDs. They must match the products created in Play Console exactly.
enum PremiumPlanType {
  yearly('premium_yearly'),
  monthly('premium_monthly'),
  lifetime('premium_lifetime'),

  /// Yearly plan at a lower price, shown only in the offer dialog.
  yearlyOffer('premium_yearly_offer');

  const PremiumPlanType(this.productId);
  final String productId;

  static PremiumPlanType? fromProductId(String id) {
    for (final type in values) {
      if (type.productId == id) return type;
    }
    return null;
  }
}

class PremiumPlanModel {
  const PremiumPlanModel({
    required this.type,
    required this.price,
    required this.rawPrice,
    required this.currencyCode,
    this.product,
  });

  final PremiumPlanType type;

  /// Localized price exactly as Google Play returned it.
  final String price;
  final double rawPrice;
  final String currencyCode;

  /// Null only for the debug sample plans, which cannot be bought.
  final ProductDetails? product;

  String get pricePerMonth =>
      NumberFormat.simpleCurrency(name: currencyCode).format(rawPrice / 12);

  /// Whole percent saved against [fullPrice]; 0 when it is not cheaper.
  int percentOff(double fullPrice) {
    if (fullPrice <= 0 || rawPrice >= fullPrice) return 0;
    return ((1 - rawPrice / fullPrice) * 100).floor();
  }
}
