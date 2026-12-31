import 'package:blood_sugar_tracker/constant/app_strings.dart';
import 'package:blood_sugar_tracker/controllers/tracker/tracker_controller.dart';
import 'package:blood_sugar_tracker/routes/app_routes.dart';
import 'package:blood_sugar_tracker/ui/record/edit_notes_tags_screen.dart';
import 'package:blood_sugar_tracker/utils/common_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'app_harness.dart';

void main() {
  tearDown(resetApp);

  /// The texts of the toasts, and whether the app was closed.
  (List<String>, List<bool>) listen(WidgetTester tester) {
    final toasts = <String>[];
    final exits = <bool>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    const toast = MethodChannel('PonnamKarthik/fluttertoast');
    messenger.setMockMethodCallHandler(toast, (call) async {
      if (call.method == 'showToast') {
        toasts.add((call.arguments as Map)['msg'] as String);
      }
      return true;
    });
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.pop') exits.add(true);
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(toast, null);
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });
    return (toasts, exits);
  }

  /// Lets one-second timers that a tap leaves behind run out.
  Future<void> finish(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 2));

  const again = 'Press back again to exit';

  testWidgets('every screen before home asks for a second back',
      (tester) async {
    final (toasts, exits) = listen(tester);

    Future<void> waitTwoSeconds() => tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 2100)),
        );

    Future<void> check({bool late = false}) async {
      toasts.clear();
      exits.clear();
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(toasts, [again]);
      expect(exits, isEmpty);
      if (late) {
        // Too late: it counts as a first back again.
        await waitTwoSeconds();
        await tester.binding.handlePopRoute();
        await tester.pump();
        expect(toasts, [again, again]);
        expect(exits, isEmpty);
      }
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(exits, hasLength(1));
    }

    await startApp(tester, {}, settle: false);
    expect(Get.currentRoute, AppRoutes.splash);
    await check();
    for (var i = 0; i < 100 && Get.currentRoute == AppRoutes.splash; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    // While the next screen is still coming in.
    await tester.pump(const Duration(milliseconds: 50));
    expect(Get.currentRoute, AppRoutes.language);
    await check(late: true);
    await tester.pumpAndSettle();
    Get.offAllNamed(AppRoutes.onboarding);
    await tester.pumpAndSettle();
    for (final button in ['NEXT', 'NEXT', 'GET STARTED']) {
      await check();
      await tester.tap(find.text(button));
      await tester.pumpAndSettle();
      // The pages are one screen.
      if (button == 'NEXT') await waitTwoSeconds();
    }
    expect(Get.currentRoute, AppRoutes.selectUnit);
    await check();
    await finish(tester);
  });

  testWidgets('language from settings just goes back', (tester) async {
    final (toasts, exits) = listen(tester);
    await startApp(tester, homePrefs);
    Get.toNamed(AppRoutes.language);
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.home);
    expect(toasts, isEmpty);
    expect(exits, isEmpty);
  });

  testWidgets('adding, changing and deleting a record show a toast',
      (tester) async {
    final (toasts, _) = listen(tester);
    await startApp(tester, homePrefs);
    final records = Get.find<TrackerController>().records;
    Finder save() => find.widgetWithText(CommonButton, AppStrings.save.tr);

    Get.toNamed(AppRoutes.addEditRecord);
    await tester.pumpAndSettle();
    await tester.tap(save());
    await tester.pumpAndSettle();
    expect(toasts, ['Record saved']);

    Get.toNamed(AppRoutes.addEditRecord, arguments: records.single);
    await tester.pumpAndSettle();
    await tester.tap(save());
    await tester.pumpAndSettle();
    expect(toasts.last, 'Record updated');

    Get.toNamed(AppRoutes.addEditRecord, arguments: records.single);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete_outline_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.delete.tr).last);
    await tester.pumpAndSettle();
    expect(toasts.last, 'Record deleted');
    expect(records, isEmpty);
    expect(toasts, hasLength(3));
    await finish(tester);
  });

  testWidgets('adding and removing a badge show a toast', (tester) async {
    final (toasts, _) = listen(tester);
    await startApp(tester, homePrefs);
    Get.to(() => const EditNotesTagsScreen(initialTags: ['Gym']));
    await tester.pumpAndSettle();
    for (final name in ['Tea', 'Tea']) {
      await tester.tap(find.text(AppStrings.add.tr));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), name);
      await tester.tap(find.text(AppStrings.add.tr).last);
      await tester.pumpAndSettle();
    }
    expect(find.text('Tea'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.remove_rounded).first);
    await tester.pumpAndSettle();
    expect(find.text('Gym'), findsNothing);
    expect(
      toasts,
      ['Badge added', 'This badge already exists', 'Badge removed'],
    );
    await finish(tester);
  });
}
