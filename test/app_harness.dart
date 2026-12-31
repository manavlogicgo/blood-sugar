import 'package:blood_sugar_tracker/constant/app_constant.dart';
import 'package:blood_sugar_tracker/controllers/premium/premium_controller.dart';
import 'package:blood_sugar_tracker/controllers/target_range/target_range_controller.dart';
import 'package:blood_sugar_tracker/controllers/theme/theme_controller.dart';
import 'package:blood_sugar_tracker/controllers/tracker/tracker_controller.dart';
import 'package:blood_sugar_tracker/data/models/premium_plan_model.dart';
import 'package:blood_sugar_tracker/main.dart';
import 'package:blood_sugar_tracker/services/ad_service/ad_services.dart';
import 'package:blood_sugar_tracker/services/ad_service/consent_service.dart';
import 'package:blood_sugar_tracker/services/app_update_service.dart';
import 'package:blood_sugar_tracker/services/log_event_manager.dart';
import 'package:blood_sugar_tracker/services/marketing/attribution_service.dart';
import 'package:blood_sugar_tracker/services/remote_config_service.dart';
import 'package:blood_sugar_tracker/theme/app_colors.dart';
import 'package:blood_sugar_tracker/utils/pref_service.dart';
import 'package:blood_sugar_tracker/utils/rate_us_prompt.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_purchase_service.dart';
import 'published_config.dart';

const homePrefs = <String, Object>{
  'is_language_done': true,
  'is_intro_done': true,
};

const noPaywallBeforeHome = {
  'organic_paywall_flow_v1_0_1': '{"onboarding_flow": {"enabled": false}, '
      '"reopen_flow": {"enabled": false}}',
};

/// Answers the app shortcut calls to Android. By default there is no shortcut.
Future<Object?> Function(MethodCall call)? shortcutHandler;

/// Starts the whole app on a phone-sized screen with a fake store.
///
/// The paywall before home is off unless [remoteConfig] turns it on.
Future<void> startApp(
  WidgetTester tester,
  Map<String, Object> prefs, {
  Map<String, String> remoteConfig = noPaywallBeforeHome,
  bool ownsPremium = false,
  List<PremiumPlanModel>? plans,
  bool settle = true,
  VoidCallback? beforeHome,
}) async {
  RemoteConfigService.testValues = {...publishedPaywall, ...remoteConfig};
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('blood_sugar_tracker/shortcuts'),
    (call) async => shortcutHandler?.call(call),
  );
  tester.view.physicalSize = const Size(1125, 2436);
  tester.view.devicePixelRatio = 3;
  // The default test font is much wider than Roboto and would overflow rows.
  tester.platformDispatcher.textScaleFactorTestValue = 0.5;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  SharedPreferences.setMockInitialValues(prefs);
  await PrefService.init();
  Get.put(ThemeController(), permanent: true);
  final store = FakePurchaseService()..plans = plans ?? fakePlans;
  if (ownsPremium) store.active = [fakePurchase('yearly_pro')];
  Get.put(PremiumController(store), permanent: true);
  Get.put(TargetRangeController(), permanent: true);
  Get.put(TrackerController(), permanent: true);
  await tester.pumpWidget(const BloodSugarApp());
  beforeHome?.call();
  await tester.pump(const Duration(seconds: 2));
  // Splash animates for ever, so a test that waits there cannot settle.
  settle ? await tester.pumpAndSettle() : await tester.pump();
}

void resetApp() {
  Get.reset();
  shortcutHandler = null;
  ADService.resetForTest();
  AppUpdateService.resetForTest();
  RateUsPrompt.resetForTest();
  appVersion = '1.0.0';
  ConsentService.canRequestAds = false;
  ConsentService.testDeviceIds = const [];
  ConsentService.privacyOptionsRequired.value = false;
  LogEventManager.onEvent = null;
  AppColors.isDark = false;
  RemoteConfigService.testValues = {};
  AttributionService.testSource = null;
}
