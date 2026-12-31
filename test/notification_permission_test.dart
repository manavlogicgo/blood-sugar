import 'package:blood_sugar_tracker/routes/app_routes.dart';
import 'package:blood_sugar_tracker/services/log_event_manager.dart';
import 'package:blood_sugar_tracker/utils/pref_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'app_harness.dart';

void main() {
  tearDown(() {
    LogEventManager.onEvent = null;
    resetApp();
  });

  // Numbers of permission_handler.
  const denied = 0, granted = 1, permanentlyDenied = 4;

  /// Android with [status]; the user answers [answer]. Returns the questions.
  List<Object?> android(
    WidgetTester tester, {
    int status = denied,
    int answer = granted,
  }) {
    final asked = <Object?>[];
    const channel = MethodChannel('flutter.baseflow.com/permissions/methods');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'checkPermissionStatus') return status;
      asked.addAll(call.arguments as List);
      return {for (final id in call.arguments as List) id: answer};
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    return asked;
  }

  testWidgets('asked once, on home, when nothing is in the way',
      (tester) async {
    final results = <Object?>[];
    LogEventManager.onEvent = (name, params) {
      if (name == 'home_notification_permission') {
        results.add(params?['result']);
      }
    };
    final asked = android(tester);
    await startApp(tester, homePrefs, settle: false);
    for (var i = 0; i < 50 && Get.currentRoute != AppRoutes.home; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(Get.currentRoute, AppRoutes.home);
    expect(asked, isEmpty);

    Get.dialog(const Dialog(child: Text('in the way')));
    await tester.pump(const Duration(seconds: 5));
    expect(asked, isEmpty);
    Get.back();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    expect(asked, hasLength(1));
    expect(results, ['allowed']);

    // Home again, such as after the paywall.
    Get.offAllNamed(AppRoutes.home);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    expect(asked, hasLength(1));
  });

  testWidgets('a refusal is respected', (tester) async {
    final asked = android(tester, answer: permanentlyDenied);
    await startApp(tester, homePrefs);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(asked, hasLength(1));
    expect(PrefService.getBool(PrefService.isNotificationAsked), isTrue);
  });

  testWidgets('not asked before home', (tester) async {
    final asked = android(tester);
    await startApp(tester, {});
    await tester.pump(const Duration(seconds: 5));
    expect(Get.currentRoute, AppRoutes.language);
    expect(asked, isEmpty);
  });

  testWidgets('nothing to ask when it is allowed', (tester) async {
    final asked = android(tester, status: granted);
    await startApp(tester, homePrefs);
    await tester.pump(const Duration(seconds: 5));
    expect(asked, isEmpty);
    expect(PrefService.getBool(PrefService.isNotificationAsked), isFalse);
  });
}
