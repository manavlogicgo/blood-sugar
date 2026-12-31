import 'package:blood_sugar_tracker/routes/app_routes.dart';
import 'package:blood_sugar_tracker/services/log_event_manager.dart';
import 'package:blood_sugar_tracker/utils/dark_mode_tile.dart';
import 'package:blood_sugar_tracker/utils/pref_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'ads_test.dart' show FakeAdsSdk, adsConfig;
import 'app_harness.dart';

void main() {
  tearDown(resetApp);

  testWidgets('three pages, then the unit, then home', (tester) async {
    final events = <String>[];
    LogEventManager.onEvent = (name, _) => events.add(name);
    await startApp(tester, {'is_language_done': true});
    expect(Get.currentRoute, AppRoutes.onboarding);

    await tester.tap(find.text('NEXT'));
    await tester.pumpAndSettle();
    expect(find.text('Track Trends & Ranges'), findsOneWidget);

    // Swiping works too, in both directions.
    await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Log Blood Sugar Easily'), findsOneWidget);
    for (var i = 0; i < 2; i++) {
      await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
    }
    expect(find.text('Insights & Private Records'), findsOneWidget);
    expect(find.text('Skip'), findsNothing);
    expect(PrefService.getBool(PrefService.isIntroDone), isFalse);

    await tester.tap(find.text('GET STARTED'));
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.selectUnit);
    expect(find.byType(DarkModeTile), findsNothing);

    await tester.tap(find.text('mg/dL'));
    await tester.tap(find.text('NEXT'));
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.home);
    expect(PrefService.getString(PrefService.bloodSugarUnit), 'mg/dL');
    expect(
      events,
      containsAllInOrder([
        'onboarding_1_view',
        'onboarding_1_next_click',
        'onboarding_2_view',
        'onboarding_1_view',
        'onboarding_2_view',
        'onboarding_3_view',
        'onboarding_3_next_click',
        'unit_screen_view',
        'unit_screen_select_click',
        'unit_screen_next_click',
        'home_view',
      ]),
    );
  });

  testWidgets('every page and the unit screen have their own ad',
      (tester) async {
    final sdk = FakeAdsSdk(tester);
    await startApp(
      tester,
      {'is_language_done': true, 'app_open_count': 1},
      remoteConfig: adsConfig({
        for (final name in [
          'onboarding_1',
          'onboarding_2',
          'onboarding_3',
          'unit_screen',
        ])
          name: {
            'adsType': 'native_large',
            'ad_unit_id': name,
            'auto_refresh': false,
            'next_page': {'enabled': false},
          },
      }),
    );
    // A small phone, where the ad leaves little room.
    tester.view.physicalSize = const Size(1080, 1920);
    await sdk.pump();
    for (final button in ['NEXT', 'NEXT', 'GET STARTED']) {
      await tester.tap(find.text(button));
      await sdk.pump();
      await tester.pump(const Duration(seconds: 1));
      await sdk.pump();
      expect(tester.takeException(), isNull);
    }
    expect(Get.currentRoute, AppRoutes.selectUnit);
    expect(
      sdk.requested.toSet(),
      {'onboarding_1', 'onboarding_2', 'onboarding_3', 'unit_screen'},
    );
  });
}
