import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../constant/app_strings.dart';
import '../../data/models/premium_plan_model.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/log_event_manager.dart';
import '../../services/marketing/meta_service.dart';
import '../../services/premium/purchase_service.dart';
import '../../services/remote_config_service.dart';
import '../../utils/app_toast.dart';
import '../../utils/pref_service.dart';

/// Owns the premium state. Google Play is the source of truth; the saved flag
/// only keeps premium working while the device is offline.
class PremiumController extends GetxController {
  PremiumController([PurchaseService? service])
      : _service = service ?? PurchaseService();

  final PurchaseService _service;
  StreamSubscription<List<PurchaseDetails>>? _updates;

  final isPremium = false.obs;
  final plans = <PremiumPlanModel>[].obs;
  final isLoadingPlans = false.obs;
  final isBusy = false.obs;
  final selectedType = PremiumPlanType.yearly.obs;

  /// Purchases are set up for Google Play only.
  bool get isSupported => defaultTargetPlatform == TargetPlatform.android;

  /// Whether a premium-only feature should be blocked.
  bool get isLocked => isSupported && !isPremium.value;

  /// Plans listed on the paywall, in the order set in Remote Config. The offer
  /// has its own dialog.
  List<PremiumPlanModel> get paywallPlans => [
        for (final type in RemoteConfigService.paywall.plans) ?planOf(type),
      ];

  PremiumPlanModel? planOf(PremiumPlanType type) =>
      plans.firstWhereOrNull((p) => p.type == type);

  PremiumPlanModel? get selectedPlan => planOf(selectedType.value);

  @override
  void onInit() {
    super.onInit();
    if (!isSupported) return;
    isPremium.value = PrefService.getBool(PrefService.isPremium);
    _updates = _service.updates.listen(
      _onPurchaseUpdates,
      onError: (Object e) {
        debugPrint('[Premium] purchase stream: $e');
        isBusy.value = false;
      },
    );
    unawaited(refreshStatus());
  }

  @override
  void onClose() {
    _updates?.cancel();
    super.onClose();
  }

  Future<void> loadPlans() async {
    if (isLoadingPlans.value) return;
    isLoadingPlans.value = true;
    selectedType.value = RemoteConfigService.paywall.defaultPlan;
    var loaded = const <PremiumPlanModel>[];
    try {
      loaded = await _service.loadPlans();
    } catch (e) {
      debugPrint('[Premium] loading plans failed: $e');
    }
    // Lets the paywall design be checked before Play Console is ready.
    if (loaded.isEmpty && kDebugMode) loaded = debugSamplePlans;
    plans.assignAll(loaded);
    // `plans` also holds plans that Remote Config hides.
    if (!paywallPlans.contains(selectedPlan) && paywallPlans.isNotEmpty) {
      selectedType.value = paywallPlans.first.type;
    }
    isLoadingPlans.value = false;
  }

  Future<void> buy(PremiumPlanModel plan) async {
    if (isBusy.value || isPremium.value) return;
    final product = plan.product;
    if (product == null) {
      AppToast.show('Sample plan: create the products in Play Console first');
      return;
    }
    isBusy.value = true;
    LogEventManager.logPaywall(
      'purchase_started',
      planId: plan.type.productId,
    );
    // Google Play may open another app to pay.
    ADService.suppressBackgroundOpenAdFor(const Duration(minutes: 10));
    try {
      // The result arrives in _onPurchaseUpdates.
      if (await _service.buy(product)) return;
    } catch (e) {
      debugPrint('[Premium] buy failed: $e');
    }
    // Also reached when this account already owns the product.
    await refreshStatus();
    isBusy.value = false;
    if (isPremium.value) return;
    LogEventManager.logPaywall(
      'purchase_failed',
      planId: plan.type.productId,
      reason: 'not_started',
    );
    AppToast.show(AppStrings.purchaseFailed.tr);
  }

  Future<void> restore() async {
    if (isBusy.value) return;
    isBusy.value = true;
    final checked = await refreshStatus();
    isBusy.value = false;
    LogEventManager.logPaywall(
      isPremium.value ? 'restore_success' : 'restore_failed',
      reason: checked ? null : 'store_unavailable',
    );
    AppToast.show(
      !checked
          ? AppStrings.storeUnavailable.tr
          : isPremium.value
              ? AppStrings.premiumRestored.tr
              : AppStrings.nothingToRestore.tr,
    );
  }

  /// Asks Google Play what is active. Returns false when Play could not be
  /// reached, in which case the last known state is kept.
  Future<bool> refreshStatus() async {
    try {
      final purchases = await _service.activePurchases();
      if (purchases == null) return false;
      final active = purchases.where(_isActivePremium).toList();
      await _setPremium(active.isNotEmpty);
      await _acknowledge(active);
      return true;
    } catch (e) {
      debugPrint('[Premium] status check failed: $e');
      return false;
    }
  }

  Future<void> _onPurchaseUpdates(List<PurchaseDetails> purchases) async {
    isBusy.value = false;
    for (final purchase in purchases) {
      switch (purchase.status) {
        case PurchaseStatus.pending:
          LogEventManager.logPaywall(
            'purchase_pending',
            planId: purchase.productID,
          );
          AppToast.show(AppStrings.purchasePending.tr);
        case PurchaseStatus.error:
          debugPrint('[Premium] purchase error: ${purchase.error?.message}');
          LogEventManager.logPaywall(
            'purchase_failed',
            planId: purchase.productID,
            reason: purchase.error?.code,
          );
          AppToast.show(AppStrings.purchaseFailed.tr);
        case PurchaseStatus.canceled:
          LogEventManager.logPaywall(
            'purchase_cancelled',
            planId: purchase.productID,
          );
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          if (!_isActivePremium(purchase)) continue;
          await _setPremium(true);
          if (purchase.status == PurchaseStatus.purchased) {
            _reportPurchase(purchase);
          }
          try {
            await _acknowledge([purchase]);
          } catch (e) {
            // Retried by refreshStatus on the next launch.
            debugPrint('[Premium] acknowledge failed: $e');
          }
      }
    }
  }

  void _reportPurchase(PurchaseDetails purchase) {
    final productId = purchase.productID;
    LogEventManager.logPaywall('purchase_success', planId: productId);
    final type = PremiumPlanType.fromProductId(productId);
    final plan = type == null ? null : planOf(type);
    if (plan == null) return;
    LogEventManager.logPurchase(
      planId: productId,
      amount: plan.rawPrice,
      currency: plan.currencyCode,
      transactionId: purchase.purchaseID,
    );
    unawaited(
      MetaService.logPurchase(
        planId: productId,
        amount: plan.rawPrice,
        currency: plan.currencyCode,
      ),
    );
  }

  bool _isActivePremium(PurchaseDetails purchase) =>
      PremiumPlanType.fromProductId(purchase.productID) != null &&
      (purchase.status == PurchaseStatus.purchased ||
          purchase.status == PurchaseStatus.restored);

  Future<void> _acknowledge(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      if (purchase.pendingCompletePurchase) await _service.acknowledge(purchase);
    }
  }

  Future<void> _setPremium(bool value) async {
    // Saved first: the ad placements read the saved flag when they rebuild.
    await PrefService.setValue(PrefService.isPremium, value);
    isPremium.value = value;
    if (value) ADService.disposeAds();
  }

  /// On in debug builds so the offer can be checked on every close.
  @visibleForTesting
  bool showOfferEveryTime = kDebugMode;

  /// The offer is shown at most once a day in release builds (and every close
  /// in debug builds so it can be tested easily), and only when really cheaper.
  bool get shouldShowOffer {
    if (!RemoteConfigService.offer.enabled) return false;
    final offer = planOf(PremiumPlanType.yearlyOffer);
    final yearly = planOf(PremiumPlanType.yearly);
    if (isPremium.value || offer == null || yearly == null) return false;
    if (offer.percentOff(yearly.rawPrice) == 0) return false;
    if (showOfferEveryTime) return true;
    return PrefService.getString(PrefService.offerShownDate) != _today;
  }

  Future<void> markOfferShown() =>
      PrefService.setValue(PrefService.offerShownDate, _today);

  String get _today => DateTime.now().toIso8601String().substring(0, 10);
}

@visibleForTesting
const debugSamplePlans = [
  PremiumPlanModel(
    type: PremiumPlanType.yearly,
    price: r'$19.99',
    rawPrice: 19.99,
    currencyCode: 'USD',
  ),
  PremiumPlanModel(
    type: PremiumPlanType.monthly,
    price: r'$2.99',
    rawPrice: 2.99,
    currencyCode: 'USD',
  ),
  PremiumPlanModel(
    type: PremiumPlanType.lifetime,
    price: r'$39.99',
    rawPrice: 39.99,
    currencyCode: 'USD',
  ),
  PremiumPlanModel(
    type: PremiumPlanType.yearlyOffer,
    price: r'$11.99',
    rawPrice: 11.99,
    currencyCode: 'USD',
  ),
];
