import 'package:blood_sugar_tracker/controllers/premium/premium_controller.dart';
import 'package:blood_sugar_tracker/data/models/premium_plan_model.dart';
import 'package:blood_sugar_tracker/utils/pref_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_purchase_service.dart';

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
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('PonnamKarthik/fluttertoast'),
      (_) async => true,
    );
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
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
    store.active = [fakePurchase('premium_yearly')];
    final c = await start();
    expect(c.isPremium.value, isTrue);
    expect(store.acknowledged, ['premium_yearly']);
  });

  test('only a completed purchase of a known product unlocks', () async {
    final c = await start();
    store.controller.add([
      fakePurchase('premium_monthly', PurchaseStatus.pending),
      fakePurchase('premium_monthly', PurchaseStatus.canceled),
      fakePurchase('something_else'),
    ]);
    await pumpEventQueue();
    expect(c.isPremium.value, isFalse);
    expect(store.acknowledged, isEmpty);

    store.controller.add([fakePurchase('premium_monthly')]);
    await pumpEventQueue();
    expect(c.isPremium.value, isTrue);
    expect(PrefService.getBool(PrefService.isPremium), isTrue);
    expect(store.acknowledged, ['premium_monthly']);
  });

  test('offer shows once a day and only when it is cheaper', () async {
    final c = await start();
    c.showOfferEveryTime = false; // As in release builds.
    expect(c.shouldShowOffer, isFalse);

    c.plans.assignAll(debugSamplePlans);
    expect(c.shouldShowOffer, isTrue);
    await c.markOfferShown();
    expect(c.shouldShowOffer, isFalse);

    await PrefService.remove(PrefService.offerShownDate);
    c.plans.removeWhere((p) => p.type == PremiumPlanType.yearlyOffer);
    c.plans.add(
      const PremiumPlanModel(
        type: PremiumPlanType.yearlyOffer,
        price: r'$19.99',
        rawPrice: 19.99,
        currencyCode: 'USD',
      ),
    );
    expect(c.shouldShowOffer, isFalse);
  });
}
