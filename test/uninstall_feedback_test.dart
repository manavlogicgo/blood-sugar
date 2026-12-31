import 'package:blood_sugar_tracker/constant/app_strings.dart';
import 'package:blood_sugar_tracker/controllers/home/home_controller.dart';
import 'package:blood_sugar_tracker/data/models/uninstall_reason.dart';
import 'package:blood_sugar_tracker/localization/app_translations.dart';
import 'package:blood_sugar_tracker/routes/app_routes.dart';
import 'package:blood_sugar_tracker/services/ad_service/ad_services.dart';
import 'package:blood_sugar_tracker/services/ad_service/dynamic_ad_widget.dart';
import 'package:blood_sugar_tracker/services/feedback_service.dart';
import 'package:blood_sugar_tracker/services/log_event_manager.dart';
import 'package:blood_sugar_tracker/services/shortcut_service.dart';
import 'package:blood_sugar_tracker/utils/rate_us_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'ads_test.dart' show FakeAdsSdk, adsConfig;
import 'app_harness.dart';

void main() {
  late List<(String, Map<String, Object>)> saved;
  late List<MethodCall> native;
  String? launchShortcut;

  void mockChannels(WidgetTester tester) {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('PonnamKarthik/fluttertoast'),
      (_) async => true,
    );
    shortcutHandler = (call) async {
      native.add(call);
      if (call.method == 'openAppInfo') return true;
      if (call.method != 'takeShortcut') return null;
      final shortcut = launchShortcut;
      launchShortcut = null;
      return shortcut;
    };
  }

  setUp(() {
    saved = [];
    native = [];
    launchShortcut = null;
    FeedbackService.testSaver =
        (collection, data) async => saved.add((collection, data));
  });
  tearDown(() {
    FeedbackService.testSaver = null;
    resetApp();
  });

  testWidgets('shortcut: reason is saved in English, then system page',
      (tester) async {
    mockChannels(tester);
    launchShortcut = 'uninstall';
    await startApp(tester, {...homePrefs, 'selected_language_code': 'hi'});
    expect(Get.currentRoute, AppRoutes.uninstallRetention);
    expect(AppStrings.uninstallContinue.tr, 'अनइंस्टॉल जारी रखें');

    await tester.tap(find.text(AppStrings.uninstallContinue.tr));
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.uninstallReason);

    // Nothing picked yet.
    await tester.tap(find.text(AppStrings.submitUninstall.tr));
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.uninstallReason);

    // "Other" needs a note.
    await tester.scrollUntilVisible(
        find.text(AppStrings.reasonOther.tr), 100,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text(AppStrings.reasonOther.tr));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.submitUninstall.tr));
    await tester.pumpAndSettle();
    expect(saved, isEmpty);

    await tester.tap(find.text(AppStrings.reasonNotNeeded.tr));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), ' ok ');
    await tester.pump();
    await tester.tap(find.text(AppStrings.submitUninstall.tr));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(Get.currentRoute, AppRoutes.uninstallThankYou);
    final (collection, data) = saved.single;
    expect(collection, 'uninstall_reasons');
    expect(data['reason'], 'I do not need it anymore');
    expect(data['reason_id'], 'not_needed');
    expect(data['note'], 'ok');

    await tester.pump(const Duration(seconds: 2));
    expect(native.map((c) => c.method), contains('openAppInfo'));

    // Came back without uninstalling.
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.home);
    expect(native.map((c) => c.method), contains('setUninstallShortcut'));
  });

  testWidgets('shortcut while the app is open: no ad covers the screen',
      (tester) async {
    mockChannels(tester);
    final sdk = FakeAdsSdk(tester);
    await startApp(
      tester,
      {...homePrefs, 'app_open_count': 5},
      remoteConfig: adsConfig({
        'background_open_app': {'ad_unit_id': 'open'},
        'uninstall_reason_native': {'ad_unit_id': 'reason'},
      }),
    );
    ShortcutService.init();
    void go(List<AppLifecycleState> states) =>
        states.forEach(tester.binding.handleAppLifecycleStateChanged);
    go([
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1600)),
    );
    // Android delivers the tap before the app is in front again.
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'blood_sugar_tracker/shortcuts',
      const StandardMethodCodec()
          .encodeMethodCall(const MethodCall('onShortcut', 'uninstall')),
      (_) {},
    );
    go([
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    await sdk.pump();
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.uninstallRetention);
    expect(sdk.requested, ['open']);
    expect(sdk.events, isNot(contains('open_ad_show')));
    expect(ADService.isFullScreenAdShowing, isFalse);

    // Typing on a small phone hides the ad, not the note.
    tester.view.physicalSize = const Size(1080, 1920);
    await tester.tap(find.text(AppStrings.uninstallContinue.tr));
    await sdk.pump();
    expect(sdk.requested, ['open', 'reason']);
    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(DynamicAdWidget).hitTestable(), findsNothing);
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();

    // Two quick taps save one reason.
    await tester.tap(find.text(AppStrings.reasonAds.tr));
    await tester.pump();
    await tester.tap(find.text(AppStrings.submitUninstall.tr));
    await tester.tap(
      find.text(AppStrings.submitUninstall.tr),
      warnIfMissed: false,
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(saved, hasLength(1));
    expect(Get.currentRoute, AppRoutes.uninstallThankYou);
    await tester.tap(find.text(AppStrings.backToHome.tr));
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.home);
    // Left in time: the system page does not open any more.
    await tester.pump(const Duration(seconds: 3));
    expect(native.map((c) => c.method), isNot(contains('openAppInfo')));
    ADService.disposeAds(); // While the fake SDK is still there.
  });

  testWidgets('back and perks lead to home', (tester) async {
    mockChannels(tester);
    launchShortcut = 'uninstall';
    await startApp(tester, homePrefs);
    // Started by the shortcut: there is no screen below.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.home);

    Get.toNamed(AppRoutes.uninstallRetention);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.perkGuide.tr));
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.home);
    expect(Get.find<HomeController>().currentIndex.value, 1);

    Get.toNamed(AppRoutes.uninstallRetention);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.perkHistory.tr));
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.history);
    Get.back();
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.home);
  });

  testWidgets('shortcut: the splash ads come first, one after the other',
      (tester) async {
    mockChannels(tester);
    launchShortcut = 'uninstall';
    final sdk = FakeAdsSdk(tester)..unitsWithoutAd.addAll(['one', 'two']);
    await startApp(
      tester,
      {...homePrefs, 'app_open_count': 5},
      settle: false,
      remoteConfig: adsConfig({
        'splash_start': {
          'adsType': 'interstitial',
          'ad_unit_list': ['one', 'two', 'three'],
        },
      }),
    );
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(sdk.requested, ['one', 'two', 'three']);
    expect(ADService.isFullScreenAdShowing, isTrue);
    expect(Get.currentRoute, isNot(AppRoutes.uninstallRetention));
    await sdk.send(sdk.lastAdId, 'onAdDismissedFullScreenContent');
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.uninstallRetention);
    expect(Get.isRegistered<HomeController>(), isFalse);
  });

  for (final (perk, route, tab) in [
    (AppStrings.perkTrack, AppRoutes.addEditRecord, 0),
    (AppStrings.perkHistory, AppRoutes.history, 0),
    (AppStrings.perkRange, AppRoutes.editTargetRange, 0),
    (AppStrings.perkGuide, AppRoutes.home, 1),
    (AppStrings.uninstallKeep, AppRoutes.home, 0),
  ]) {
    testWidgets('started by the shortcut: $perk opens $route', (tester) async {
      mockChannels(tester);
      launchShortcut = 'uninstall';
      await startApp(tester, homePrefs);
      expect(Get.currentRoute, AppRoutes.uninstallRetention);
      final button = find.text(perk.tr);
      await tester.tap(button);
      await tester.tap(button, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(Get.currentRoute, route);
      if (route != AppRoutes.home) {
        // Back leads to home, never to the uninstall screens.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }
      expect(Get.currentRoute, AppRoutes.home);
      expect(Get.find<HomeController>().currentIndex.value, tab);
      expect(Navigator.of(Get.context!).canPop(), isFalse);
    });
  }

  testWidgets('1 to 3 stars open feedback, 4 and 5 Google Play',
      (tester) async {
    mockChannels(tester);
    final opened = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      (call) async {
        opened.add((call.arguments as Map)['url'] as String);
        return true;
      },
    );
    await startApp(tester, homePrefs);
    final events = <String>[];
    LogEventManager.onEvent = (name, _) => events.add(name);

    Future<void> openSheet() async {
      showRateUsSheet(Get.context!);
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.rateOnPlay.tr), findsOneWidget);
    }

    for (final stars in [1, 2, 3]) {
      await openSheet();
      await tester.tap(find.byIcon(Icons.star_outline_rounded).at(stars - 1));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.rateOnPlay.tr), findsNothing);
      await tester.tap(find.text(AppStrings.submit.tr));
      await tester.pumpAndSettle();
      expect(Get.currentRoute, AppRoutes.feedback);
      if (stars < 3) {
        Get.back();
        await tester.pumpAndSettle();
      }
    }
    expect(opened, isEmpty);

    // An empty message is not saved.
    await tester.tap(find.text(AppStrings.feedbackSubmit.tr));
    await tester.pumpAndSettle();
    expect(saved, isEmpty);
    await tester.tap(find.text(AppStrings.topicAds.tr));
    await tester.enterText(find.byType(TextField), 'Too many');
    await tester.tap(find.text(AppStrings.feedbackSubmit.tr));
    await tester.pumpAndSettle();
    expect(saved.single.$1, 'user_feedback');
    expect(saved.single.$2, containsPair('topic', 'Ads'));
    expect(saved.single.$2, containsPair('message', 'Too many'));
    expect(saved.single.$2, containsPair('stars', 3));
    expect(Get.currentRoute, AppRoutes.home);

    for (final stars in [4, 5]) {
      await openSheet();
      await tester.tap(find.byIcon(Icons.star_outline_rounded).at(stars - 1));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.rateOnPlay.tr));
      await tester.pumpAndSettle();
      expect(Get.currentRoute, AppRoutes.home);
    }
    expect(opened, hasLength(2));
    expect(opened.first, startsWith('market://details?id='));
    await tester.pump(const Duration(seconds: 2)); // Toast timer.
  });

  test('refused feedback is reported', () async {
    FeedbackService.testSaver = (_, _) async => throw Exception('denied');
    expect(
      await FeedbackService.saveFeedback(FeedbackTopic.ads, message: 'x'),
      isFalse,
    );
  });

  test('every list text has an English text to save', () {
    final keys = [
      for (final reason in UninstallReason.values) reason.textKey,
      for (final topic in FeedbackTopic.values) topic.textKey,
    ];
    for (final key in keys) {
      expect(AppTranslations.englishOf(key), matches(RegExp(r'^[ -~]+$')));
      expect(AppTranslations.englishOf(key), isNot(key));
    }
  });
}
