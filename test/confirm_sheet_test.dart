import 'package:blood_sugar_tracker/constant/app_strings.dart';
import 'package:blood_sugar_tracker/controllers/home/home_controller.dart';
import 'package:blood_sugar_tracker/controllers/tracker/tracker_controller.dart';
import 'package:blood_sugar_tracker/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'app_harness.dart';

const _withRecord = <String, Object>{
  ...homePrefs,
  'saved_blood_sugar_records_v1':
      '[{"id":"1","valueMgDl":80,"condition":"default"}]',
};

void main() {
  tearDown(resetApp);

  testWidgets('record is deleted only after confirming', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('PonnamKarthik/fluttertoast'),
      (_) async => true,
    );
    await startApp(tester, _withRecord);
    final records = Get.find<TrackerController>().records;
    Get.toNamed(AppRoutes.addEditRecord, arguments: records.first);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.delete_outline_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.cancel.tr));
    await tester.pumpAndSettle();
    expect(records, hasLength(1));
    expect(Get.currentRoute, AppRoutes.addEditRecord);

    await tester.tap(find.byIcon(Icons.delete_outline_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.delete.tr));
    await tester.pumpAndSettle();
    expect(records, isEmpty);
    expect(Get.currentRoute, AppRoutes.home);
    await tester.pump(const Duration(seconds: 2)); // Toast timer.
  });

  testWidgets('back on home goes to tracker, then asks to exit',
      (tester) async {
    var exits = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') exits++;
        return null;
      },
    );
    await startApp(tester, homePrefs);
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(Get.find<HomeController>().currentIndex.value, 0);
    expect(find.text(AppStrings.exitTitle.tr), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.exitTitle.tr), findsOneWidget);

    // Back again only closes the sheet.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.exitTitle.tr), findsNothing);
    expect(exits, 0);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.exit.tr));
    await tester.pumpAndSettle();
    expect(exits, 1);
  });
}
