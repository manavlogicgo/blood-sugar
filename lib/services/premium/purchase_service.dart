import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import '../../data/models/premium_plan_model.dart';

/// Thin wrapper around Google Play Billing.
class PurchaseService {
  static const _timeout = Duration(seconds: 15);

  InAppPurchase get _iap => InAppPurchase.instance;

  Stream<List<PurchaseDetails>> get updates => _iap.purchaseStream;

  /// The products of [ids] that Google Play sells. Empty when the store is
  /// unreachable.
  Future<List<PremiumPlanModel>> loadPlans(Set<String> ids) async {
    if (!await _iap.isAvailable().timeout(_timeout)) return const [];
    final response = await _iap.queryProductDetails(ids).timeout(_timeout);
    if (response.notFoundIDs.isNotEmpty) {
      debugPrint('[Premium] not in Play Console: ${response.notFoundIDs}');
    }
    return [for (final id in ids) ?planOf(id, response.productDetails)];
  }

  /// Play returns one entry for the base plan of a subscription and one for
  /// each offer this user can get. The base plan has the price that is paid in
  /// the end; a trial or intro offer is what gets bought.
  @visibleForTesting
  static PremiumPlanModel? planOf(String id, List<ProductDetails> all) {
    final found = all.where((product) => product.id == id).toList();
    final base = found.firstWhereOrNull((p) => _offerOf(p)?.offerId == null);
    if (base == null) return null;
    final phases = _offerOf(base)?.pricingPhases;
    if (phases == null) {
      return PremiumPlanModel(
        product: base,
        price: base.price,
        rawPrice: base.rawPrice,
        currencyCode: base.currencyCode,
      );
    }

    PremiumPlanModel plan(ProductDetails product, {int? days, IntroOffer? intro}) =>
        PremiumPlanModel(
          product: product,
          price: phases.last.formattedPrice,
          rawPrice: phases.last.priceAmountMicros / 1000000,
          currencyCode: phases.last.priceCurrencyCode,
          period: PlanPeriod.parse(phases.last.billingPeriod),
          trialDays: days ?? 0,
          intro: intro,
        );

    PremiumPlanModel? withIntro;
    for (final product in found) {
      final offer = _offerOf(product);
      if (offer?.offerId == null) continue;
      if (offer!.basePlanId != _offerOf(base)!.basePlanId) continue;
      // The paywall can explain one step before the normal price, not more.
      if (offer.pricingPhases.length != 2) continue;
      final first = offer.pricingPhases.first;
      final period = PlanPeriod.parse(
        first.billingPeriod,
        cycles: first.billingCycleCount,
      );
      if (period == null) continue;
      if (first.priceAmountMicros == 0) return plan(product, days: period.days);
      withIntro ??= plan(
        product,
        intro: (
          price: first.formattedPrice,
          rawPrice: first.priceAmountMicros / 1000000,
          period: period,
        ),
      );
    }
    return withIntro ?? plan(base);
  }

  /// Null for a one-time product.
  static SubscriptionOfferDetailsWrapper? _offerOf(ProductDetails product) {
    if (product is! GooglePlayProductDetails) return null;
    final index = product.subscriptionIndex;
    return index == null
        ? null
        : product.productDetails.subscriptionOfferDetails![index];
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
