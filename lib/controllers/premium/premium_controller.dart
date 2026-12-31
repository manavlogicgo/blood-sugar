import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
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

/// Owns the premium state. Only Google Play decides: it is asked at every start
/// and every return to the app. The saved flag just bridges the time Play cannot
/// be asked, for at most [offlineGrace] after its last yes.
class PremiumController extends GetxController {
  PremiumController([PurchaseService? service])
      : _service = service ?? PurchaseService();

  final PurchaseService _service;

  @visibleForTesting
  PurchaseService get service => _service;
  StreamSubscription<List<PurchaseDetails>>? _updates;
  AppLifecycleListener? _lifecycle;

  static const offlineGrace = Duration(days: 7);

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

  /// Every enabled plan of the paywall, in Remote Config order. One that Google
  /// Play does not name is shown without a price.
  List<PaywallPlanConfig> get paywallPlans =>
      RemoteConfigService.paywall.main.plans;

  /// The same for the "View all plans" sheet; empty while that is off.
  List<PaywallPlanConfig> get viewAllPlans {
    final config = RemoteConfigService.paywall;
    return config.viewAllEnabled ? config.viewAll.plans : const [];
  }

  /// Whether anything on the paywall can really be bought.
  bool get hasPlansForSale => [...paywallPlans, ...viewAllPlans]
      .any((plan) => planOf(plan.productId) != null);

  PremiumPlanModel? planOf(String productId) =>
      plans.firstWhereOrNull((p) => p.productId == productId);

  /// Savings are shown against the plan that is paid every month.
  PremiumPlanModel? get monthlyPlan => plans.firstWhereOrNull(
        (p) => p.period == const PlanPeriod(1, PeriodUnit.month),
      );

  PremiumPlanModel? get offerPlan =>
      planOf(RemoteConfigService.offer.plan.productId);

  /// The plan to show a saving against: paid as often, at the normal price.
  /// Null when only the offer is, then no saving is shown.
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
    if (PrefService.getBool(PrefService.isPremium)) {
      if (_savedPremiumIsFresh) {
        isPremium.value = true;
      } else {
        // The ad placements read the saved flag.
        unawaited(PrefService.setValue(PrefService.isPremium, false));
      }
    }
    _updates = _service.updates.listen(
      _onPurchaseUpdates,
      onError: (Object e) {
        debugPrint('[Premium] purchase stream: $e');
        isBusy.value = false;
      },
    );
    // Splash asks again, and waits for the answer before the first ad.
    unawaited(refreshStatus());
    // Finds out about a refund, an expiry or a purchase on another phone.
    _lifecycle = AppLifecycleListener(onResume: refreshStatus);
  }

  /// A clock that was changed a lot does not count as fresh either.
  bool get _savedPremiumIsFresh {
    final confirmed = DateTime.fromMillisecondsSinceEpoch(
      PrefService.getInt(PrefService.premiumConfirmedAt),
    );
    return DateTime.now().difference(confirmed).abs() < offlineGrace;
  }

  @override
  void onClose() {
    _updates?.cancel();
    _lifecycle?.dispose();
    super.onClose();
  }

  /// Also a plan that the paywall does not have. Null when Google Play does not
  /// sell it. The short name, such as `yearly`, is fine too.
  Future<PremiumPlanModel?> findPlan(String id) async {
    final ids = [id, '${id}_pro'];
    PremiumPlanModel? firstOf(List<PremiumPlanModel> list) => ids
        .map((id) => list.firstWhereOrNull((plan) => plan.productId == id))
        .nonNulls
        .firstOrNull;
    final known = firstOf(plans);
    if (known != null) return known;
    try {
      return firstOf(await _service.loadPlans(ids.toSet()));
    } catch (e) {
      debugPrint('[Premium] loading $id failed: $e');
      return null;
    }
  }

  /// [select] is chosen on the paywall when it is there.
  Future<void> loadPlans({String? select}) async {
    if (isLoadingPlans.value) return;
    isLoadingPlans.value = true;
    var loaded = const <PremiumPlanModel>[];
    try {
      // Which plans to sell, and their texts, are only in Remote Config.
      if (RemoteConfigService.paywall.productIds.isEmpty) {
        await RemoteConfigService.refresh();
      }
      _select(select);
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
    // Another one may have been tapped in the meantime.
    _select(selectedId.value);
    isLoadingPlans.value = false;
  }

  void _select(String? productId) =>
      selectedId.value = paywallPlans.any((plan) => plan.productId == productId)
          ? productId!
          : RemoteConfigService.paywall.main.selectedOf(paywallPlans) ?? '';

  /// The buy button of a plan without a price: asks Google Play again. It does
  /// not buy, so that nobody pays a price that was not shown.
  Future<void> retryPrice(String productId) async {
    if (isBusy.value || isLoadingPlans.value) return;
    isBusy.value = true;
    await loadPlans(select: selectedId.value);
    isBusy.value = false;
    if (planOf(productId) == null) {
      AppToast.show(AppTranslations.englishOf(AppStrings.storeUnavailable));
    }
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
        RemoteConfigService.paywall.productIds.contains(productId)
            ? monthlyPlan
            : offerRegularPlan;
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
    await _rememberStarted(plan, source);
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

  Future<bool>? _refreshing;

  /// Counts purchases, so that an answer asked for before one is not used.
  int _bought = 0;

  /// Asks Google Play what is active. Returns false when Play could not be
  /// reached, in which case the last known state is kept for [offlineGrace].
  Future<bool> refreshStatus() =>
      _refreshing ??= _refresh().whenComplete(() => _refreshing = null);

  Future<bool> _refresh() async {
    final boughtBefore = _bought;
    List<PurchaseDetails>? purchases;
    try {
      purchases = await _service.activePurchases();
    } catch (e) {
      debugPrint('[Premium] status check failed: $e');
    }
    if (purchases == null) {
      if (isPremium.value && !_savedPremiumIsFresh) await _setPremium(false);
      return false;
    }
    final active = purchases.where(_isActive).toList();
    if (active.isEmpty && _bought != boughtBefore) return true;
    await _setPremium(active.isNotEmpty);
    for (final purchase in active) {
      // Not acknowledged is new: paid while the app was closed.
      if (purchase.pendingCompletePurchase) await _reportPurchase(purchase);
    }
    await _acknowledge(active);
    return true;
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
          if (!_isActive(purchase)) {
            // Play answers "ok" without a purchase now and then. Ask what is
            // really owned instead of unlocking.
            debugPrint('[Premium] empty purchase ignored');
            _attempt = null;
            await refreshStatus();
            continue;
          }
          _bought++;
          await _setPremium(true);
          if (purchase.status == PurchaseStatus.purchased) {
            await _reportPurchase(purchase);
          }
          await _acknowledge([purchase]);
      }
    }
  }

  /// Kept until the purchase is done, which can be days later and after a
  /// restart. By then Google Play has no trial or intro price to report.
  Future<void> _rememberStarted(PremiumPlanModel plan, String source) =>
      PrefService.setValue(
        PrefService.startedPurchase,
        jsonEncode({
          'details': {
            ...planDetails(plan.productId),
            'purchase_source': source,
          },
          ..._saleOf(plan),
        }),
      );

  static Map<String, dynamic> _saleOf(PremiumPlanModel plan) => {
        'type': plan.period == null ? 'lifetime' : 'subscription',
        'amount': plan.firstPayment,
        'regular_price': plan.rawPrice,
        'currency': plan.currencyCode,
        'is_trial': plan.trialDays > 0,
      };

  Map<String, dynamic>? _started(String productId) {
    try {
      final json = jsonDecode(PrefService.getString(PrefService.startedPurchase))
          as Map<String, dynamic>;
      return (json['details'] as Map)['product_id'] == productId ? json : null;
    } catch (_) {
      return null;
    }
  }

  /// Sends the events of a new purchase exactly once, whoever finds it first:
  /// Google Play's answer to [buy] or [refreshStatus].
  Future<void> _reportPurchase(PurchaseDetails purchase) async {
    final productId = purchase.productID;
    final key =
        '$productId|${purchase.verificationData.serverVerificationData}';
    if (PrefService.getString(PrefService.reportedPurchase) == key) return;
    // Known at once, before the first wait.
    unawaited(PrefService.setValue(PrefService.reportedPurchase, key));

    final started = _started(productId);
    final details = {
      ..._resultDetails(productId),
      ...?started?['details'] as Map<String, dynamic>?,
    };
    _attempt = null;
    LogEventManager.logPaywall('purchase_success', {
      ...details,
      'transaction_id': ?purchase.purchaseID,
    });
    var sale = started;
    if (sale == null) {
      // Not bought through the paywall, such as with a code in Google Play.
      final plan = await findPlan(productId);
      if (plan != null) sale = _saleOf(plan);
    }
    LogEventManager.logPurchaseSuccess(
      planId: planIdOf(productId),
      productId: productId,
      purchaseType: sale?['type'] as String? ?? 'unknown',
      amount: (sale?['amount'] as num?)?.toDouble(),
      currency: sale?['currency'] as String?,
      isTrial: sale?['is_trial'] == true,
      source: details['purchase_source'] as String? ?? 'unknown',
    );
    if (sale != null) {
      MetaService.logPurchase(
        planId: productId,
        amount: (sale['amount'] as num).toDouble(),
        regularPrice: (sale['regular_price'] as num).toDouble(),
        currency: sale['currency'] as String,
      );
    }
    await PrefService.remove(PrefService.startedPurchase);
  }

  /// A completed purchase of a real product: not pending, and with the token
  /// Google Play gives to each one. The app sells nothing but premium, so every
  /// product counts. Users keep it when a product ID is later replaced in
  /// Remote Config.
  bool _isActive(PurchaseDetails purchase) =>
      (purchase.status == PurchaseStatus.purchased ||
          purchase.status == PurchaseStatus.restored) &&
      purchase.error == null &&
      purchase.productID.isNotEmpty &&
      purchase.verificationData.serverVerificationData.isNotEmpty;

  Future<void> _acknowledge(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      if (!purchase.pendingCompletePurchase) continue;
      try {
        await _service.acknowledge(purchase);
      } catch (e) {
        // Tried again by the next refreshStatus.
        debugPrint('[Premium] acknowledge failed: $e');
      }
    }
  }

  Future<void> _setPremium(bool value) async {
    // Saved first: the ad placements read the saved flag when they rebuild.
    await PrefService.setValue(PrefService.isPremium, value);
    if (value) {
      await PrefService.setValue(
        PrefService.premiumConfirmedAt,
        DateTime.now().millisecondsSinceEpoch,
      );
    }
    isPremium.value = value;
    if (value) ADService.disposeAds();
  }

  /// Remote Config alone decides: the offer shows whenever it is on there, with
  /// the product named there, also without a price from Google Play.
  bool get shouldShowOffer =>
      RemoteConfigService.offer.enabled && !isPremium.value;
}
