import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:blood_sugar_tracker/controllers/premium/premium_controller.dart';
import 'package:blood_sugar_tracker/data/models/premium_plan_model.dart';
import 'package:blood_sugar_tracker/services/log_event_manager.dart';
import 'package:blood_sugar_tracker/services/remote_config_service.dart';
import 'package:blood_sugar_tracker/utils/pref_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_purchase_service.dart';
import 'published_config.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late FakePurchaseService store;

  Future<PremiumController> start({
    bool savedPremium = false,
    int daysAgo = 1,
  }) async {
    SharedPreferences.setMockInitialValues({
      'is_premium': savedPremium,
      'premium_confirmed_at': DateTime.now()
          .subtract(Duration(days: daysAgo))
          .millisecondsSinceEpoch,
    });
    await PrefService.init();
    final controller = Get.put(PremiumController(store));
    await pumpEventQueue();
    return controller;
  }

  setUp(() {
    store = FakePurchaseService();
    RemoteConfigService.testValues = publishedPaywall;
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('PonnamKarthik/fluttertoast'),
      (_) async => true,
    );
  });

  tearDown(() {
    LogEventManager.onEvent = null;
    debugDefaultTargetPlatformOverride = null;
    RemoteConfigService.testValues = {};
    Get.reset();
  });

  test('expired subscription removes premium', () async {
    final c = await start(savedPremium: true);
    expect(c.isPremium.value, isFalse);
    expect(PrefService.getBool(PrefService.isPremium), isFalse);
  });

  test('offline keeps the saved premium state', () async {
    store.active = null;
    final c = await start(savedPremium: true);
    expect(c.isPremium.value, isTrue);
  });

  test('offline premium ends a week after the last yes of Google Play',
      () async {
    store.active = null;
    final c = await start(savedPremium: true, daysAgo: 8);
    expect(c.isPremium.value, isFalse);
    expect(PrefService.getBool(PrefService.isPremium), isFalse);
  });

  test('a pending purchase or an empty answer never unlocks', () async {
    store.active = [
      fakePurchase('yearly_pro', PurchaseStatus.pending),
      fakePurchase(''),
    ];
    final c = await start();
    expect(c.isPremium.value, isFalse);
    // What the package makes of an "ok" without a purchase.
    store.controller.add([fakePurchase('')]);
    await pumpEventQueue();
    expect(c.isPremium.value, isFalse);
    expect(PrefService.getBool(PrefService.isPremium), isFalse);
    expect(store.acknowledged, isEmpty);
  });

  test('coming back to the app asks Google Play again', () async {
    store.active = [fakePurchase('yearly_pro')];
    final c = await start();
    Future<void> comeBack() async {
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        binding.handleAppLifecycleStateChanged(state);
      }
      await pumpEventQueue();
    }

    store.active = []; // Refunded or expired.
    await comeBack();
    expect(c.isPremium.value, isFalse);
    store.active = [fakePurchase('monthly_pro')];
    await comeBack();
    expect(c.isPremium.value, isTrue);
  });

  test('an old answer does not undo a purchase', () async {
    final c = await start();
    final answer = Completer<void>();
    store.answer = answer.future;
    final check = c.refreshStatus();
    store.controller.add([fakePurchase('yearly_pro')]);
    await pumpEventQueue();
    answer.complete();
    await check;
    expect(c.isPremium.value, isTrue);
  });

  test('active purchase restores premium and is acknowledged', () async {
    store.active = [fakePurchase('yearly_pro')];
    final c = await start();
    expect(c.isPremium.value, isTrue);
    expect(store.acknowledged, ['yearly_pro']);
  });

  test('only a completed purchase unlocks', () async {
    final c = await start();
    store.controller.add([
      fakePurchase('monthly_pro', PurchaseStatus.pending),
      fakePurchase('monthly_pro', PurchaseStatus.canceled),
    ]);
    await pumpEventQueue();
    expect(c.isPremium.value, isFalse);
    expect(store.acknowledged, isEmpty);

    store.controller.add([fakePurchase('monthly_pro')]);
    await pumpEventQueue();
    expect(c.isPremium.value, isTrue);
    expect(PrefService.getBool(PrefService.isPremium), isTrue);
    expect(store.acknowledged, ['monthly_pro']);
  });

  test('purchase events say which plan, where and how it ended', () async {
    final sent = <String, Map<String, dynamic>>{};
    LogEventManager.onEvent = (name, params) => sent[name] = params ?? {};
    store.plans = fakePlans;
    final c = await start();
    await c.loadPlans();
    final yearly = c.planOf('yearly_pro')!;

    await c.buy(yearly, source: 'plans_sheet');
    const plan = {
      'plan_id': 'yearly',
      'product_id': 'yearly_pro',
      'plan_title': 'Yearly',
      'plan_subtitle': 'About \$1.67 per month',
      'badge': 'SAVE 44%',
      'price': 19.99,
      'currency': 'USD',
      'price_string': '\$19.99',
      'offer_type': 'none',
      'is_trial': false,
      'paywall_source': 'inapp',
      'purchase_source': 'plans_sheet',
    };
    expect(sent['paywall_purchase_started'], plan);

    // Google Play names no product when the user cancels.
    store.controller.add([fakePurchase('', PurchaseStatus.canceled)]);
    await pumpEventQueue();
    expect(sent['paywall_purchase_cancelled'], {
      ...plan,
      'duration_sec': 0,
      'reason': 'user_cancelled',
    });

    await c.buy(yearly);
    store.controller.add([fakePurchase('yearly_pro')]);
    await pumpEventQueue();
    expect(sent['paywall_purchase_success'], {
      ...plan,
      'purchase_source': 'paywall',
      'duration_sec': 0,
    });
    expect(sent['purchase_success'], {
      'plan_id': 'yearly',
      'product_id': 'yearly_pro',
      'purchase_type': 'subscription',
      'coins': 0,
      'is_trial': false,
      'source': 'paywall',
      'value': 19.99,
      'currency': 'USD',
    });
    expect(sent['inapp_paywall_purchase'], sent['paywall_purchase_success']);
    // Firebase logs in_app_purchase itself: a second one counts double.
    expect(sent, isNot(contains('purchase')));
  });

  test('every purchase is reported once, also when found later', () async {
    var sent = <(String, Map<String, dynamic>?)>[];
    LogEventManager.onEvent = (name, params) => sent.add((name, params));
    Iterable<Map<String, dynamic>?> of(String name) =>
        sent.where((one) => one.$1 == name).map((one) => one.$2);
    final paid = fakePlan('yearly_pro', 19.99, PeriodUnit.year);
    store.plans = [
      PremiumPlanModel(
        product: paid.product,
        price: paid.price,
        rawPrice: paid.rawPrice,
        currencyCode: paid.currencyCode,
        period: paid.period,
        trialDays: 3,
      ),
    ];
    final c = await start();
    await c.loadPlans();
    await c.buy(c.planOf('yearly_pro')!, source: 'offer_dialog');
    // Paid while the app was away; Google Play has no trial any more.
    store
      ..plans = [paid]
      ..active = [fakePurchase('yearly_pro')];
    await c.loadPlans();
    await c.refreshStatus();
    store.controller.add([fakePurchase('yearly_pro')]);
    await pumpEventQueue();
    await c.refreshStatus();
    expect(of('paywall_purchase_success'), hasLength(1));
    expect(of('purchase_success').single, {
      'plan_id': 'yearly',
      'product_id': 'yearly_pro',
      'purchase_type': 'subscription',
      'coins': 0,
      'is_trial': true,
      'source': 'offer_dialog',
      'value': 0,
      'currency': 'USD',
    });
  });

  test('a purchase without a known price is still reported', () async {
    final sent = <String, Map<String, dynamic>>{};
    LogEventManager.onEvent = (name, params) => sent[name] = params ?? {};
    await start();
    store.controller.add([fakePurchase('old_plan')]);
    await pumpEventQueue();
    expect(sent['purchase_success'], containsPair('product_id', 'old_plan'));
    expect(sent['purchase_success'], isNot(contains('value')));
  });

  test('a purchase of an earlier install is not new', () async {
    final sent = <String>[];
    LogEventManager.onEvent = (name, _) => sent.add(name);
    store.active = [
      fakePurchase('yearly_pro')..pendingCompletePurchase = false,
    ];
    final c = await start();
    await c.refreshStatus();
    expect(c.isPremium.value, isTrue);
    expect(sent, isNot(contains('purchase_success')));
  });

  test('a free trial is a success without revenue', () async {
    final sent = <String, Map<String, dynamic>>{};
    LogEventManager.onEvent = (name, params) => sent[name] = params ?? {};
    final paid = fakePlan('weekly_pro', 1.49, PeriodUnit.week);
    store.plans = [
      PremiumPlanModel(
        product: paid.product,
        price: paid.price,
        rawPrice: paid.rawPrice,
        currencyCode: paid.currencyCode,
        period: paid.period,
        trialDays: 3,
      ),
    ];
    final c = await start();
    await c.loadPlans();
    await c.buy(c.planOf('weekly_pro')!);
    expect(
      sent['paywall_purchase_started'],
      allOf(
        containsPair('trial_days', 3),
        containsPair('offer_type', 'trial'),
        containsPair('is_trial', true),
      ),
    );
    store.controller.add([fakePurchase('weekly_pro')]);
    await pumpEventQueue();
    expect(sent['purchase_success'], containsPair('value', 0));
    expect(sent['purchase_success'], containsPair('is_trial', true));
    expect(sent, isNot(contains('purchase')));
  });

  test('restore says why it failed', () async {
    final sent = <String, Map<String, dynamic>>{};
    LogEventManager.onEvent = (name, params) => sent[name] = params ?? {};
    final c = await start();
    await c.restore();
    expect(sent['paywall_restore_failed'], {
      'paywall_source': 'inapp',
      'reason': 'nothing_to_restore',
    });
    store.active = null;
    await c.restore();
    expect(sent['paywall_restore_failed']!['reason'], 'store_unavailable');
  });

  test('Remote Config alone decides about the offer', () async {
    void useOffer(Map<String, dynamic> offer) =>
        RemoteConfigService.testValues = {
          ...publishedPaywall,
          offerKey: jsonEncode(offer),
        };
    final c = await start();
    // Google Play has no price yet: it is shown without one.
    expect(c.offerPlan, isNull);
    expect(c.shouldShowOffer, isTrue);

    // Any product, also one of the paywall that saves nothing, or a new one.
    store.plans = [...fakePlans, fakePlan('brand_new_key', 5, PeriodUnit.month)];
    for (final id in [
      'yearly_pro',
      'monthly_pro',
      'weekly_pro',
      'lifetime_pro',
      'brand_new_key',
    ]) {
      useOffer({
        'plan': {'product_id': id},
      });
      await c.loadPlans();
      expect(c.offerPlan?.productId, id);
      expect(c.shouldShowOffer, isTrue, reason: id);
    }

    useOffer({
      'enabled': false,
      'plan': {'product_id': 'yearly_pro'},
    });
    expect(c.shouldShowOffer, isFalse);
    useOffer({
      'plan': {'product_id': 'yearly_pro', 'enabled': false},
    });
    expect(c.shouldShowOffer, isFalse);
  });

  test('a product ID that is no longer sold keeps premium', () async {
    store.active = [fakePurchase('replaced_id')];
    expect((await start()).isPremium.value, isTrue);
  });
}
