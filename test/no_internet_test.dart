import 'package:blood_sugar_tracker/constant/app_strings.dart';
import 'package:blood_sugar_tracker/routes/app_routes.dart';
import 'package:blood_sugar_tracker/services/connectivity_service.dart';
import 'package:blood_sugar_tracker/services/log_event_manager.dart';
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

  late bool internet;
  late List<String> toasts;
  late List<String> events;

  setUp(() {
    internet = true;
    toasts = [];
    events = [];
    ConnectivityService.testCheck = () async => internet;
    LogEventManager.onEvent = (name, _) => events.add(name);
  });

  void listenToToasts(WidgetTester tester) {
    const channel = MethodChannel('PonnamKarthik/fluttertoast');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'showToast') {
        toasts.add((call.arguments as Map)['msg'] as String);
      }
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  }

  final title = find.text('No internet connection');
  final tryAgain = find.text('Try again');

  /// Long enough for the second look before the screen comes.
  Future<void> check(WidgetTester tester) async {
    ConnectivityService.refresh();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  testWidgets('started without internet: splash waits', (tester) async {
    listenToToasts(tester);
    internet = false;
    await startApp(tester, homePrefs, settle: false);
    await tester.pump(const Duration(seconds: 30));
    expect(title, findsOneWidget);
    expect(Get.currentRoute, AppRoutes.splash);

    await tester.tap(tryAgain);
    await tester.pump();
    await tester.pump();
    expect(toasts, ['Still no internet connection']);
    expect(title, findsOneWidget);
    // System back does not get past it.
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(title, findsOneWidget);
    expect(toasts, hasLength(1));

    internet = true;
    await tester.tap(tryAgain);
    await tester.pumpAndSettle();
    expect(title, findsNothing);
    expect(Get.currentRoute, AppRoutes.home);
    expect(
      events,
      containsAllInOrder([
        'no_internet_view',
        'no_internet_try_again_click',
        'no_internet_back_click',
        'no_internet_restored',
      ]),
    );
  });

  testWidgets('lost while writing: covered, and nothing is lost',
      (tester) async {
    await startApp(tester, homePrefs);
    Get.toNamed(AppRoutes.feedback);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Half a sent');
    Get.dialog(const Dialog(child: Text('a dialog')));
    await tester.pumpAndSettle();

    internet = false;
    await check(tester);
    expect(title, findsOneWidget);
    expect(find.text('a dialog').hitTestable(), findsNothing);
    expect(tester.testTextInput.isVisible, isFalse);
    await tester.binding.handlePopRoute();
    await tester.pump();

    // Comes back by itself, without a tap.
    internet = true;
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(title, findsNothing);
    expect(find.text('a dialog').hitTestable(), findsOneWidget);
    expect(Get.currentRoute, isNot(AppRoutes.home));
    expect(find.text('Half a sent'), findsOneWidget);
  });

  testWidgets('a short gap or the background does not count', (tester) async {
    await startApp(tester, homePrefs);
    internet = false;
    ConnectivityService.refresh();
    await tester.pump(const Duration(milliseconds: 500));
    internet = true;
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(title, findsNothing);

    internet = false;
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    ConnectivityService.refresh();
    await tester.pump(const Duration(seconds: 2));
    expect(ConnectivityService.isOnline.value, isTrue);
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    // Coming back checks again.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(title, findsOneWidget);
    expect(find.text(AppStrings.retry.tr), findsOneWidget);

    internet = true;
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(title, findsNothing);
  });
}
