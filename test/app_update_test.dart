import 'dart:async';

import 'package:blood_sugar_tracker/constant/app_constant.dart';
import 'package:blood_sugar_tracker/constant/app_strings.dart';
import 'package:blood_sugar_tracker/data/models/update_config_model.dart';
import 'package:blood_sugar_tracker/routes/app_routes.dart';
import 'package:blood_sugar_tracker/services/app_update_service.dart';
import 'package:blood_sugar_tracker/services/log_event_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:in_app_update/in_app_update.dart';

import 'app_harness.dart';

class FakePlay extends UpdateStore {
  var availability = UpdateAvailability.updateAvailable;
  Object? checkError;
  int checks = 0, immediate = 0, flexible = 0, installs = 0;
  var answer = Completer<AppUpdateResult>();
  final states = StreamController<InstallStatus>.broadcast();

  @override
  bool get isSupported => true;

  @override
  Stream<InstallStatus> get installStates => states.stream;

  @override
  Future<AppUpdateInfo> check() async {
    checks++;
    if (checkError case final error?) throw error;
    return AppUpdateInfo(
      updateAvailability: availability,
      immediateUpdateAllowed: true,
      immediateAllowedPreconditions: null,
      flexibleUpdateAllowed: true,
      flexibleAllowedPreconditions: null,
      availableVersionCode: 7,
      installStatus: InstallStatus.unknown,
      packageName: 'p',
      clientVersionStalenessDays: null,
      updatePriority: 0,
    );
  }

  @override
  Future<AppUpdateResult> startImmediate() {
    immediate++;
    return (answer = Completer()).future;
  }

  @override
  Future<AppUpdateResult> startFlexible() {
    flexible++;
    return (answer = Completer()).future;
  }

  @override
  Future<void> install() {
    installs++;
    return Completer<void>().future;
  }
}

void main() {
  late FakePlay play;
  late List<String> events;
  Map<String, dynamic>? lastParams;

  setUp(() => play = FakePlay());
  tearDown(resetApp);

  Future<void> start(
    WidgetTester tester,
    String config, {
    Map<String, Object> prefs = const {},
    bool settle = true,
  }) async {
    events = [];
    LogEventManager.onEvent = (name, params) {
      if (!name.contains('_update_')) return;
      events.add(name);
      lastParams = params;
    };
    AppUpdateService.store = play;
    await startApp(
      tester,
      {...homePrefs, ...prefs},
      remoteConfig: {...noPaywallBeforeHome, 'update_config': config},
      settle: settle,
    );
  }

  Future<void> answer(WidgetTester tester, AppUpdateResult result) async {
    play.answer.complete(result);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  const force = '{"force_update": true, "force_version": "1.0.1"}';
  const soft = '{"soft_update": true, "soft_version": "1.0.1"}';

  test('only versions below the given one are asked; force wins', () {
    expect(UpdateConfig.isOlder('1.0.9', '1.0.10'), isTrue);
    expect(UpdateConfig.isOlder('1.0', '1.0.0'), isFalse);
    expect(UpdateConfig.isOlder('1.0.1', '1.0.1+9'), isFalse);
    expect(UpdateConfig.isOlder('1.0.0', 'abc'), isFalse);

    final both = UpdateConfig.fromJson(const {
      'force_update': true,
      'force_version': '1.0.4',
      'soft_update': true,
      'soft_version': '1.0.5',
    });
    expect(both.kindFor('1.0.3'), UpdateKind.force);
    expect(both.kindFor('1.0.4'), UpdateKind.soft);
    expect(both.kindFor('1.0.5'), UpdateKind.none);
    final off = UpdateConfig.fromJson(const {
      'force_update': false,
      'force_version': '9.0.0',
    });
    expect(off.kindFor('1.0.0'), UpdateKind.none);
    expect(UpdateConfig.fromJson(const {}).kindFor('1.0.0'), UpdateKind.none);
  });

  testWidgets('force: splash stays until the update is there', (tester) async {
    await start(tester, force, settle: false);
    for (var i = 0; i < 30 && play.immediate == 0; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    for (var i = 1; i <= 2; i++) {
      expect(play.immediate, i);
      expect(Get.currentRoute, AppRoutes.splash);
      play.answer.complete(AppUpdateResult.userDeniedUpdate);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(Get.currentRoute, AppRoutes.splash);
    play.availability = UpdateAvailability.updateNotAvailable;
    await answer(tester, AppUpdateResult.success);
    expect(Get.currentRoute, AppRoutes.home);
    expect(events.take(3), [
      'force_update_shown',
      'force_update_refused',
      'force_update_shown',
    ]);
  });

  testWidgets('force: no newer version on Play opens the app', (tester) async {
    play.availability = UpdateAvailability.updateNotAvailable;
    await start(tester, force);
    expect(Get.currentRoute, AppRoutes.home);
    expect(play.immediate, 0);
  });

  testWidgets('force: an error or a screen that never opens does not block',
      (tester) async {
    await start(tester, force, settle: false);
    expect(Get.currentRoute, AppRoutes.splash);
    await tester.pump(const Duration(seconds: 11));
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.home);

    play.checkError = PlatformException(code: 'TASK_FAILURE');
    var passed = false;
    unawaited(AppUpdateService.runForceUpdate().then((_) => passed = true));
    await tester.pump();
    expect(passed, isTrue);
  });

  testWidgets('soft: downloads behind home, then offers a restart',
      (tester) async {
    await start(tester, soft);
    expect(Get.currentRoute, AppRoutes.home);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(play.immediate, 0);
    expect(play.flexible, 1);
    expect(find.text(AppStrings.restart.tr), findsNothing);
    play.states.add(InstallStatus.downloading);
    await tester.pump();
    await answer(tester, AppUpdateResult.success);
    expect(find.text(AppStrings.updateReady.tr), findsOneWidget);
    expect(events, [
      'soft_update_shown',
      'soft_update_accepted',
      'soft_update_downloaded',
    ]);
    expect(lastParams, {
      'current_version': '1.0.0',
      'update_type': 'soft',
      'latest_version': '1.0.1',
    });

    // Only on the first tab.
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.restart.tr), findsNothing);
    await tester.tap(find.text(AppStrings.navTracker.tr));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.restart.tr));
    expect(play.installs, 1);

    // The new version starts.
    appVersion = '1.0.1';
    events.clear();
    AppUpdateService.logIfInstalled();
    await tester.pump();
    AppUpdateService.logIfInstalled();
    expect(events, ['soft_update_installed']);
    expect(lastParams, {
      'current_version': '1.0.1',
      'update_type': 'soft',
      'from_version': '1.0.0',
    });
  });

  testWidgets('soft: a refused version is not asked again', (tester) async {
    await start(tester, soft, prefs: {'soft_update_refused': 7});
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(play.checks, 1);
    expect(play.flexible, 0);
    expect(events, isEmpty);
  });

  testWidgets('the current version is never asked', (tester) async {
    await start(tester, '{"force_update": true, "force_version": "1.0.0", '
        '"soft_update": true, "soft_version": "1.0.0"}');
    await tester.pump(const Duration(seconds: 2));
    expect(Get.currentRoute, AppRoutes.home);
    expect(play.checks, 0);
  });
}
