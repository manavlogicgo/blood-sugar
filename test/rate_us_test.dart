import 'package:blood_sugar_tracker/constant/app_strings.dart';
import 'package:blood_sugar_tracker/data/models/rate_us_config_model.dart';
import 'package:blood_sugar_tracker/routes/app_routes.dart';
import 'package:blood_sugar_tracker/services/rate_us_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'app_harness.dart';

void main() {
  tearDown(resetApp);

  Finder sheet() => find.text(AppStrings.rateAskTitle.tr);

  Future<void> start(
    WidgetTester tester, {
    Map<String, Object> prefs = const {},
    String config = '{}',
  }) =>
      startApp(
        tester,
        {...homePrefs, ...prefs},
        remoteConfig: {...noPaywallBeforeHome, 'rate_us_config': config},
      );

  Future<void> saveRecord(WidgetTester tester) async {
    Get.toNamed(AppRoutes.addEditRecord);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.save.tr));
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.home);
  }

  test('counts, repeat and broken values', () {
    final config = RateUsConfig.fromJson(const {
      'save_trigger_counts': [6, 'x', 2],
      'save_repeat_interval': 4,
      'session_trigger_counts': <int>[],
      'high_rating_action': 'wrong',
      'low_rating_action': 'store',
    });
    bool due(int n) => config.save.matches(n);
    expect([for (var n = 0; n < 16; n++) if (due(n)) n], [2, 6, 10, 14]);
    expect(config.session.matches(3), isFalse);
    expect(config.highRatingAction, RateUsAction.store);
    expect(config.lowRatingAction, RateUsAction.store);

    final defaults = RateUsConfig.fromJson(const {});
    expect(
      [for (var n = 0; n < 13; n++) if (defaults.session.matches(n)) n],
      [3, 6, 9, 12],
    );
  });

  testWidgets('third app open asks after the delay, not over a screen',
      (tester) async {
    await start(tester, prefs: {'app_open_count': 3});
    expect(sheet(), findsNothing);
    Get.toNamed(AppRoutes.unit);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    expect(sheet(), findsNothing);
    Get.back();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(sheet(), findsOneWidget);
  });

  testWidgets('second app open and switched off do not ask', (tester) async {
    await start(tester, prefs: {'app_open_count': 2});
    await tester.pump(const Duration(seconds: 5));
    expect(sheet(), findsNothing);

    resetApp();
    await start(
      tester,
      prefs: {'app_open_count': 3},
      config: '{"enabled": false}',
    );
    await tester.pump(const Duration(seconds: 5));
    expect(sheet(), findsNothing);
  });

  testWidgets('third record asks; a low rating may be asked again',
      (tester) async {
    await start(tester, prefs: {'rate_us_save_count': 1});
    await saveRecord(tester);
    await tester.pump(const Duration(seconds: 5));
    expect(sheet(), findsNothing);

    await saveRecord(tester);
    expect(sheet(), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(sheet(), findsOneWidget);
    await tester.tap(find.byIcon(Icons.star_outline_rounded).at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.submit.tr));
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.feedback);
    expect(RateUsService.canAsk, isTrue);
  });

  testWidgets('nobody is asked again after a high rating', (tester) async {
    await start(
      tester,
      prefs: {'rate_us_save_count': 2, 'rate_us_has_high_rated': true},
    );
    await saveRecord(tester);
    await tester.pump(const Duration(seconds: 5));
    expect(sheet(), findsNothing);
  });
}
