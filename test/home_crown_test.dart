import 'package:blood_sugar_tracker/constant/app_strings.dart';
import 'package:blood_sugar_tracker/controllers/home/home_controller.dart';
import 'package:blood_sugar_tracker/controllers/premium/premium_controller.dart';
import 'package:blood_sugar_tracker/controllers/settings/settings_controller.dart';
import 'package:blood_sugar_tracker/controllers/tracker/tracker_controller.dart';
import 'package:blood_sugar_tracker/data/models/blood_sugar_record_model.dart';
import 'package:blood_sugar_tracker/routes/app_routes.dart';
import 'package:blood_sugar_tracker/services/log_event_manager.dart';
import 'package:blood_sugar_tracker/ui/premium/crown_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'app_harness.dart';

void main() {
  tearDown(resetApp);

  testWidgets('the crown is beside history and opens the paywall once',
      (tester) async {
    await startApp(tester, homePrefs);
    final events = <String>[];
    LogEventManager.onEvent = (name, _) => events.add(name);
    final crown = find.byTooltip(AppStrings.goPremium.tr);
    final history = find.byTooltip(AppStrings.history.tr);
    // Without a record there is no history to open.
    expect(crown, findsOneWidget);
    expect(history, findsNothing);

    Get.find<TrackerController>().records.add(
          BloodSugarRecordModel(
            id: '1',
            valueMgDl: 100,
            condition: SugarCondition.defaultCondition,
            dateTime: DateTime.now(),
          ),
        );
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(crown).dx,
      greaterThan(tester.getCenter(history).dx),
    );
    expect(tester.getCenter(crown).dy, tester.getCenter(history).dy);

    await tester.tap(crown);
    await tester.tap(crown, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.paywall);
    for (final event in ['home_crown_click', 'paywall_view']) {
      expect(events.where((name) => name == event), hasLength(1));
    }
    Get.back();
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.home);

    await tester.tap(history);
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.history);
    Get.back();
    await tester.pumpAndSettle();

    // Nothing to sell any more.
    Get.find<PremiumController>().isPremium.value = true;
    await tester.pumpAndSettle();
    expect(crown, findsNothing);
    expect(find.byType(CrownButton), findsOneWidget);
  });

  testWidgets('someone who owns premium never sees the crown', (tester) async {
    await startApp(tester, homePrefs, ownsPremium: true);
    expect(Get.currentRoute, AppRoutes.home);
    expect(find.byTooltip(AppStrings.goPremium.tr), findsNothing);
  });

  testWidgets('export is free', (tester) async {
    await startApp(tester, homePrefs);
    expect(Get.find<PremiumController>().isLocked, isTrue);
    Get.find<HomeController>().changeTab(2);
    await tester.pumpAndSettle();
    await Get.find<SettingsController>().exportCsv();
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.home);
  });
}
