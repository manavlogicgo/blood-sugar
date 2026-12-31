import 'package:blood_sugar_tracker/constant/app_strings.dart';
import 'package:blood_sugar_tracker/controllers/tracker/tracker_controller.dart';
import 'package:blood_sugar_tracker/data/models/blood_sugar_record_model.dart';
import 'package:blood_sugar_tracker/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'app_harness.dart';

void main() {
  tearDown(resetApp);

  testWidgets('empty home switches to the record list', (tester) async {
    await startApp(tester, homePrefs);
    expect(find.text(AppStrings.addFirstRecord.tr), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);

    Get.find<TrackerController>().records.add(
      BloodSugarRecordModel(
        id: '1',
        valueMgDl: 90,
        condition: SugarCondition.defaultCondition,
        dateTime: DateTime.now(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.addFirstRecord.tr), findsNothing);
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });

  testWidgets('add button opens the new record screen', (tester) async {
    await startApp(tester, homePrefs);
    await tester.tap(find.text(AppStrings.addFirstRecord.tr));
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.addEditRecord);
  });
}
