import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../constant/app_strings.dart';
import '../../data/models/paywall_config_model.dart';
import '../../data/models/paywall_flow_model.dart';
import '../../data/models/premium_plan_model.dart';
import '../../localization/app_translations.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/log_event_manager.dart';
import '../../services/marketing/meta_service.dart';
import '../../services/premium/purchase_service.dart';
import '../../services/remote_config_service.dart';
import '../../utils/app_toast.dart';
import '../../utils/pref_service.dart';
import '../../ui/premium/paywall_texts.dart';

/// Owns the premium state. Google Play is the source of truth; the saved flag
/// only keeps premium working while the device is offline.
class PremiumController extends GetxController {
  PremiumController([PurchaseService? service])
      : _service = service ?? PurchaseService();

  final PurchaseService _service;
  StreamSubscription<List<PurchaseDetails>>? _updates;

  final isPremium = false.obs;

  /// What Google Play sells. Empty until it answers: the app shows no price of
  /// its own.
  final plans = <PremiumPlanModel>[].obs;
  final isLoadingPlans = false.obs;
  final isBusy = false.obs;

  /// Product selected on the paywall.
  final selectedId = ''.obs;

  /// Purchases are set up for Google Play only.
  bool get isSupported => defaultTargetPlatform == TargetPlatform.android;

  /// Whether a premium-only feature should be blocked.
  bool get isLocked => isSupported && !isPremium.value;

  /// Plans of the paywall that Google Play sells, in Remote Config order.
  List<PaywallPlanConfig> get paywallPlans =>
      _onSale(RemoteConfigService.paywall.main);

  /// The same for the "View all plans" sheet; empty while that is off.
  List<PaywallPlanConfig> get viewAllPlans {
    final config = RemoteConfigService.paywall;
    return config.viewAllEnabled ? _onSale(config.viewAll) : const [];
  }

  List<PaywallPlanConfig> _onSale(PaywallPlanList list) => [
        for (final plan in list.plans)
          if (planOf(plan.productId) != null) plan,
      ];

  PremiumPlanModel? planOf(String productId) =>
      plans.firstWhereOrNull((p) => p.productId == productId);

  /// Savings are shown against the plan that is paid every month.
  PremiumPlanModel? get monthlyPlan => plans.firstWhereOrNull(
        (p) => p.period == const PlanPeriod(1, PeriodUnit.month),
      );

  PremiumPlanModel? get offerPlan =>
      planOf(RemoteConfigService.offer.plan.productId);

  /// The plan the offer is cheaper than: paid as often, at the normal price.
  PremiumPlanModel? get offerRegularPlan {
    final offer = offerPlan;
    return plans.firstWhereOrNull(
      (p) => p.productId != offer?.productId && p.period == offer?.period,
    );
  }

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
    var loaded = const <PremiumPlanModel>[];
    try {
      // Which plans to sell, and their texts, are only in Remote Config.
      if (RemoteConfigService.paywall.productIds.isEmpty) {
        await RemoteConfigService.refresh();
      }
      final ids = {
        ...RemoteConfigService.paywall.productIds,
        if (RemoteConfigService.offer.enabled)
          RemoteConfigService.offer.plan.productId,
      };
      if (ids.isNotEmpty) loaded = await _service.loadPlans(ids);
    } catch (e) {
      debugPrint('[Premium] loading plans failed: $e');
    }
    plans.assignAll(loaded);
    selectedId.value =
        RemoteConfigService.paywall.main.selectedOf(paywallPlans) ?? '';
    isLoadingPlans.value = false;
  }

  // ── Events ────────────────────────────────────────────────────────────────

  /// What opened the paywall, for events. Set by the paywall.
  PaywallEntry paywallSource = PaywallEntry.inapp;

  /// The purchase that is running, for the events of its result.
  ({String productId, String source, Stopwatch clock})? _attempt;

  PaywallPlanConfig? _configOf(String productId) {
    final paywall = RemoteConfigService.paywall;
    return [
      ...paywall.main.plans,
      ...paywall.viewAll.plans,
      RemoteConfigService.offer.plan,
    ].firstWhereOrNull((plan) => plan.productId == productId);
  }

  String planIdOf(String productId) =>
      _configOf(productId)?.planId ?? productId;

  /// Everything known about a plan, for plan and purchase events.
  Map<String, dynamic> planDetails(String productId) {
    final plan = planOf(productId);
    final config = _configOf(productId);
    final comparedTo =
        productId == offerPlan?.productId ? offerRegularPlan : monthlyPlan;
    final texts = plan == null || config == null
        ? null
        : PlanCardTexts(config, plan, comparedTo);
    String? filled(String? text) => (text ?? '').isEmpty ? null : text;
    return {
      'plan_id': planIdOf(productId),
      'product_id': productId,
      'plan_title': ?filled(texts?.title),
      'plan_subtitle': ?filled(texts?.description),
      'badge': ?filled(texts?.badge),
      if (plan != null) ...{
        'price': plan.rawPrice,
        'currency': plan.currencyCode,
        'price_string': plan.price,
        'intro_price': ?plan.intro?.price,
        if (plan.trialDays > 0) 'trial_days': plan.trialDays,
        'offer_type': plan.trialDays > 0
            ? 'trial'
            : plan.intro != null
                ? 'intro'
                : 'none',
        'is_trial': plan.trialDays > 0,
      },
      'paywall_source': paywallSource.name,
    };
  }

  /// Google Play names no product when the user cancels, so [_attempt] does.
  Map<String, dynamic> _resultDetails(String productId) {
    final attempt = _attempt;
    final id = productId.isEmpty ? attempt?.productId ?? '' : productId;
    return {
      ...planDetails(id),
      if (attempt != null && attempt.productId == id) ...{
        'purchase_source': attempt.source,
        'duration_sec': attempt.clock.elapsed.inSeconds,
      },
    };
  }

  /// [source]: `paywall`, `plans_sheet` or `offer_dialog`.
  Future<void> buy(PremiumPlanModel plan, {String source = 'paywall'}) async {
    if (isBusy.value || isPremium.value) return;
    isBusy.value = true;
    _attempt = (
      productId: plan.productId,
      source: source,
      clock: Stopwatch()..start(),
    );
    LogEventManager.logPaywall('purchase_started', {
      ...planDetails(plan.productId),
      'purchase_source': source,
    });
    // Google Play may open another app to pay.
    ADService.suppressBackgroundOpenAdFor(const Duration(minutes: 10));
    Object? error;
    try {
      // The result arrives in _onPurchaseUpdates.
      if (await _service.buy(plan.product)) return;
    } catch (e) {
      debugPrint('[Premium] buy failed: $e');
      error = e;
    }
    // Also reached when this account already owns the product.
    await refreshStatus();
    isBusy.value = false;
    if (isPremium.value) return;
    LogEventManager.logPaywall('purchase_failed', {
      ..._resultDetails(plan.productId),
      'reason': 'not_started',
      'error_message': ?error?.toString(),
    });
    _attempt = null;
    AppToast.show(AppTranslations.englishOf(AppStrings.purchaseFailed));
  }

  Future<void> restore() async {
    if (isBusy.value) return;
    isBusy.value = true;
    final checked = await refreshStatus();
    isBusy.value = false;
    LogEventManager.logPaywall(
      isPremium.value ? 'restore_success' : 'restore_failed',
      {
        'paywall_source': paywallSource.name,
        if (!isPremium.value)
          'reason': checked ? 'nothing_to_restore' : 'store_unavailable',
      },
    );
    AppToast.show(
      !checked
          ? AppTranslations.englishOf(AppStrings.storeUnavailable)
          : isPremium.value
              ? AppTranslations.englishOf(AppStrings.premiumRestored)
              : AppTranslations.englishOf(AppStrings.nothingToRestore),
    );
  }

  /// Asks Google Play what is active. Returns false when Play could not be
  /// reached, in which case the last known state is kept.
  Future<bool> refreshStatus() async {
    try {
      final purchases = await _service.activePurchases();
      if (purchases == null) return false;
      final active = purchases.where(_isActive).toList();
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
            _resultDetails(purchase.productID),
          );
          AppToast.show(AppTranslations.englishOf(AppStrings.purchasePending));
        case PurchaseStatus.error:
          debugPrint('[Premium] purchase error: ${purchase.error?.message}');
          LogEventManager.logPaywall('purchase_failed', {
            ..._resultDetails(purchase.productID),
            'reason': purchase.error?.code ?? 'unknown',
            'error_message': ?purchase.error?.message,
          });
          _attempt = null;
          AppToast.show(AppTranslations.englishOf(AppStrings.purchaseFailed));
        case PurchaseStatus.canceled:
          LogEventManager.logPaywall('purchase_cancelled', {
            ..._resultDetails(purchase.productID),
            'reason': 'user_cancelled',
          });
          _attempt = null;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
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
    final details = _resultDetails(productId);
    _attempt = null;
    LogEventManager.logPaywall('purchase_success', {
      ...details,
      'transaction_id': ?purchase.purchaseID,
    });
    final plan = planOf(productId);
    if (plan == null) return;
    final type = plan.period == null ? 'lifetime' : 'subscription';
    // Unknown when it was started before the app was closed.
    final source = details['purchase_source'] as String? ?? 'unknown';
    LogEventManager.logPurchaseSuccess(
      planId: planIdOf(productId),
      productId: productId,
      purchaseType: type,
      amount: plan.firstPayment,
      currency: plan.currencyCode,
      isTrial: plan.trialDays > 0,
      source: source,
    );
    // Nothing is paid yet on the first day of a free trial.
    if (plan.firstPayment <= 0) return;
    LogEventManager.logPurchase(
      planId: planIdOf(productId),
      productId: productId,
      planType: type,
      amount: plan.firstPayment,
      currency: plan.currencyCode,
      source: source,
      transactionId: purchase.purchaseID,
    );
    unawaited(
      MetaService.logPurchase(
        planId: productId,
        amount: plan.firstPayment,
        currency: plan.currencyCode,
      ),
    );
  }

  /// The app sells nothing but premium, so every product counts. Users keep it
  /// when a product ID is later replaced in Remote Config.
  bool _isActive(PurchaseDetails purchase) =>
      purchase.status == PurchaseStatus.purchased ||
      purchase.status == PurchaseStatus.restored;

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
    final offer = offerPlan;
    if (isPremium.value || offer == null) return false;
    if (offer.percentOff(offerRegularPlan) == 0) return false;
    if (showOfferEveryTime) return true;
    return PrefService.getString(PrefService.offerShownDate) != _today;
  }

  Future<void> markOfferShown() =>
      PrefService.setValue(PrefService.offerShownDate, _today);

  String get _today => DateTime.now().toIso8601String().substring(0, 10);
}
