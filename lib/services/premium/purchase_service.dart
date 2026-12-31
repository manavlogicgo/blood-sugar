import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import '../../data/models/premium_plan_model.dart';

/// Thin wrapper around Google Play Billing.
class PurchaseService {
  static const _timeout = Duration(seconds: 15);

  InAppPurchase get _iap => InAppPurchase.instance;

  Stream<List<PurchaseDetails>> get updates => _iap.purchaseStream;

  /// Plans that exist in Play Console. Empty when the store is unreachable.
  Future<List<PremiumPlanModel>> loadPlans() async {
    if (!await _iap.isAvailable().timeout(_timeout)) return const [];
    final response = await _iap
        .queryProductDetails({
          for (final type in PremiumPlanType.values) type.productId,
        })
        .timeout(_timeout);
    if (response.notFoundIDs.isNotEmpty) {
      debugPrint('[Premium] not in Play Console: ${response.notFoundIDs}');
    }
    return [
      for (final type in PremiumPlanType.values)
        if (_basePlan(response.productDetails, type) case final product?)
          PremiumPlanModel(
            type: type,
            price: product.price,
            rawPrice: product.rawPrice,
            currencyCode: product.currencyCode,
            product: product,
          ),
    ];
  }

  /// Play returns one entry per subscription offer. Use the base plan, so that
  /// the price shown is the price the user keeps paying.
  ProductDetails? _basePlan(List<ProductDetails> all, PremiumPlanType type) {
    for (final product in all) {
      if (product.id != type.productId) continue;
      if (product is! GooglePlayProductDetails) return product;
      final index = product.subscriptionIndex;
      if (index == null) return product;
      final offer = product.productDetails.subscriptionOfferDetails![index];
      if (offer.offerId == null) return product;
    }
    return null;
  }

  Future<bool> buy(ProductDetails product) => _iap.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: product),
      );

  /// Purchases Google Play currently considers active. Expired subscriptions
  /// are not included. Null when Play could not be asked.
  Future<List<PurchaseDetails>?> activePurchases() async {
    if (!await _iap.isAvailable().timeout(_timeout)) return null;
    final response = await _iap
        .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>()
        .queryPastPurchases()
        .timeout(_timeout);
    return response.error == null ? response.pastPurchases : null;
  }

  /// Google refunds purchases that are not acknowledged within three days.
  Future<void> acknowledge(PurchaseDetails purchase) =>
      _iap.completePurchase(purchase);
}
