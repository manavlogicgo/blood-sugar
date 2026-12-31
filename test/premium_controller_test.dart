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

  Future<PremiumController> start({bool savedPremium = false}) async {
    SharedPreferences.setMockInitialValues({'is_premium': savedPremium});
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
    expect(sent['purchase'], {
      'plan_id': 'yearly',
      'plan_type': 'subscription',
      'source': 'paywall',
      'value': 19.99,
      'currency': 'USD',
    });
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

  test('offer shows once a day and only when it is cheaper', () async {
    final c = await start();
    c.showOfferEveryTime = false; // As in release builds.
    expect(c.shouldShowOffer, isFalse);

    c.plans.assignAll(fakePlans);
    expect(c.shouldShowOffer, isTrue);
    await c.markOfferShown();
    expect(c.shouldShowOffer, isFalse);

    await PrefService.remove(PrefService.offerShownDate);
    c.plans.removeWhere((p) => p.productId == 'yearly_pro_offer');
    c.plans.add(
      fakePlan('yearly_pro_offer', 19.99, PeriodUnit.year),
    );
    expect(c.shouldShowOffer, isFalse);
  });

  test('a product ID that is no longer sold keeps premium', () async {
    store.active = [fakePurchase('replaced_id')];
    expect((await start()).isPremium.value, isTrue);
  });
}
