import 'package:blood_sugar_tracker/constant/app_strings.dart';
import 'package:blood_sugar_tracker/routes/app_routes.dart';
import 'package:blood_sugar_tracker/ui/record/condition_picker_sheet.dart';
import 'package:blood_sugar_tracker/ui/record/edit_notes_tags_screen.dart';
import 'package:blood_sugar_tracker/ui/record/notes_tag_sheet.dart';
import 'package:blood_sugar_tracker/utils/app_sheet.dart';
import 'package:blood_sugar_tracker/utils/confirm_sheet.dart';
import 'package:blood_sugar_tracker/utils/rate_us_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'app_harness.dart';

void main() {
  tearDown(resetApp);

  void openBadges() => Navigator.of(Get.key.currentContext!)
      .push(
        MaterialPageRoute<void>(
          builder: (_) => const EditNotesTagsScreen(initialTags: ['Morning']),
        ),
      )
      .ignore();

  /// Opens every sheet of the app and closes it again.
  Future<void> forEachSheet(
    WidgetTester tester,
    Future<void> Function(String name) check,
  ) async {
    BuildContext context() => Get.key.currentContext!;
    Future<void> tap(Finder finder) async {
      await tester.tap(finder.first);
      await tester.pumpAndSettle();
    }

    final sheets = <String, Future<void> Function()>{
      'rate': () async => showRateUsSheet(context()).ignore(),
      'confirm': () async => showConfirmSheet(
            context: context(),
            name: 'exit_sheet',
            icon: Icons.logout_rounded,
            title: AppStrings.exitTitle.tr,
            message: AppStrings.exitMsg.tr,
            confirmText: AppStrings.exit.tr,
          ).ignore(),
      'filter': () async => showConditionPickerSheet(
            context: context(),
            selected: null,
            includeAll: true,
            onSelect: (_) {},
          ).ignore(),
      'condition': () async => showConditionPickerSheet(
            context: context(),
            selected: null,
            includeAll: false,
            onSelect: (_) {},
          ).ignore(),
      'notes': () async => showNotesTagSheet(
            context: context(),
            selectedTags: const [],
            onSave: (_) {},
          ).ignore(),
      'average': () => tap(find.byIcon(Icons.keyboard_arrow_down_rounded)),
      'badge': () async {
        openBadges();
        await tester.pumpAndSettle();
        await tap(find.byIcon(Icons.add_rounded).last);
      },
      'range': () async {
        Get.toNamed(AppRoutes.editTargetRange);
        await tester.pumpAndSettle();
        await tap(find.byIcon(Icons.edit_rounded));
      },
    };
    for (final MapEntry(key: name, value: open) in sheets.entries) {
      await open();
      await tester.pumpAndSettle();
      expect(find.byType(AppSheet), findsOneWidget, reason: name);
      await check(name);
      Navigator.of(tester.element(find.byType(AppSheet))).pop();
      await tester.pumpAndSettle();
      Get.until((route) => route.settings.name == AppRoutes.home);
      await tester.pumpAndSettle();
    }
  }

  Finder surface() => find
      .descendant(of: find.byType(AppSheet), matching: find.byType(Container))
      .first;

  testWidgets('every sheet touches the left, right and bottom edge',
      (tester) async {
    await startApp(tester, homePrefs);
    final screen = tester.getRect(find.byType(MaterialApp));
    await forEachSheet(tester, (name) async {
      final sheet = tester.getRect(surface());
      expect(sheet.left, 0, reason: name);
      expect(sheet.right, screen.right, reason: name);
      expect(sheet.bottom, screen.bottom, reason: name);
    });
  });

  testWidgets('full width on a wide screen, and above the keyboard',
      (tester) async {
    await startApp(tester, homePrefs);
    tester.view.physicalSize = const Size(2700, 2400);
    await tester.pumpAndSettle();
    showRateUsSheet(Get.key.currentContext!).ignore();
    await tester.pumpAndSettle();
    expect(tester.getSize(surface()).width, 900);
    Get.back();
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(1125, 2436);
    await tester.pumpAndSettle();
    openBadges();
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_rounded).last);
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.text(AppStrings.add.tr).last).bottom,
      lessThan(812 - 300),
    );
  });
}
