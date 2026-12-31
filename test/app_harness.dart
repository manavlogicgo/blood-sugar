import 'package:blood_sugar_tracker/constant/app_constant.dart';
import 'package:blood_sugar_tracker/controllers/premium/premium_controller.dart';
import 'package:blood_sugar_tracker/controllers/target_range/target_range_controller.dart';
import 'package:blood_sugar_tracker/controllers/theme/theme_controller.dart';
import 'package:blood_sugar_tracker/controllers/tracker/tracker_controller.dart';
import 'package:blood_sugar_tracker/data/models/premium_plan_model.dart';
import 'package:blood_sugar_tracker/main.dart';
import 'package:blood_sugar_tracker/services/ad_service/ad_services.dart';
import 'package:blood_sugar_tracker/services/ad_service/consent_service.dart';
import 'package:blood_sugar_tracker/services/analytics/screen_analytics_mixin.dart';
import 'package:blood_sugar_tracker/services/app_update_service.dart';
import 'package:blood_sugar_tracker/services/connectivity_service.dart';
import 'package:blood_sugar_tracker/services/log_event_manager.dart';
import 'package:blood_sugar_tracker/services/marketing/attribution_service.dart';
import 'package:blood_sugar_tracker/services/marketing/meta_service.dart';
import 'package:blood_sugar_tracker/services/notification_permission_service.dart';
import 'package:blood_sugar_tracker/services/notifications/local_notification_service.dart';
import 'package:blood_sugar_tracker/services/remote_config_service.dart';
import 'package:blood_sugar_tracker/theme/app_colors.dart';
import 'package:blood_sugar_tracker/utils/pref_service.dart';
import 'package:blood_sugar_tracker/utils/rate_us_prompt.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
// ignore: implementation_imports
import 'package:google_mobile_ads/src/ump/user_messaging_codec.dart';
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
  Duration? playAnswersAfter,
  List<PremiumPlanModel>? plans,
  bool settle = true,
  VoidCallback? beforeHome,
}) async {
  RemoteConfigService.testValues = {...publishedPaywall, ...remoteConfig};
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('blood_sugar_tracker/shortcuts'),
    (call) async => shortcutHandler?.call(call),
  );
  _answerConsent(tester);
  _answerNotifications(tester);
  ConnectivityService.testCheck ??= () async => true;
  ConnectivityService.startForTest();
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
  if (playAnswersAfter != null) store.answer = Future.delayed(playAnswersAfter);
  Get.put(PremiumController(store), permanent: true);
  Get.put(TargetRangeController(), permanent: true);
  Get.put(TrackerController(), permanent: true);
  SystemBackObserver.start();
  await tester.pumpWidget(const BloodSugarApp());
  beforeHome?.call();
  await tester.pump(const Duration(seconds: 2));
  // Splash animates for ever, so a test that waits there cannot settle.
  settle ? await tester.pumpAndSettle() : await tester.pump();
}

/// The consent SDK has nothing to ask, unless a test has its own.
void _answerConsent(WidgetTester tester) {
  final channel = MethodChannel(
    'plugins.flutter.io/google_mobile_ads/ump',
    StandardMethodCodec(UserMessagingCodec()),
  );
  final messenger = tester.binding.defaultBinaryMessenger;
  if (!messenger.checkMockMessageHandler(channel.name, null)) return;
  messenger.setMockMethodCallHandler(
    channel,
    (call) async => switch (call.method.split('#').last) {
      'canRequestAds' => false,
      'getConsentStatus' || 'getPrivacyOptionsRequirementStatus' => 0,
      _ => null,
    },
  );
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
}

/// Android has no local notifications, unless a test has its own answers.
void _answerNotifications(WidgetTester tester) {
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  final messenger = tester.binding.defaultBinaryMessenger;
  if (!messenger.checkMockMessageHandler(channel.name, null)) return;
  messenger.setMockMethodCallHandler(
    channel,
    (_) async => throw PlatformException(code: 'none'),
  );
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
}

void resetApp() {
  ConnectivityService.resetForTest();
  MetaService.resetForTest();
  Get.reset();
  shortcutHandler = null;
  ADService.resetForTest();
  AppUpdateService.resetForTest();
  RateUsPrompt.resetForTest();
  NotificationPermissionService.resetForTest();
  LocalNotificationService.resetForTest();
  appVersion = '1.0.0';
  ConsentService.canRequestAds = false;
  ConsentService.testDeviceIds = const [];
  ConsentService.privacyOptionsRequired.value = false;
  LogEventManager.onEvent = null;
  AppColors.isDark = false;
  RemoteConfigService.resetForTest();
  AttributionService.testSource = null;
}
