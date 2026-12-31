import 'package:blood_sugar_tracker/routes/app_routes.dart';
import 'package:blood_sugar_tracker/theme/app_colors.dart';
import 'package:blood_sugar_tracker/utils/dark_mode_tile.dart';
import 'package:blood_sugar_tracker/utils/pref_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'app_harness.dart';

Color? _scaffoldColor(WidgetTester tester) =>
    tester.widget<Scaffold>(find.byType(Scaffold).last).backgroundColor;

void main() {
  tearDown(resetApp);

  testWidgets('settings toggle recolors every home tab', (tester) async {
    await startApp(tester, {
      'is_language_done': true,
      'is_intro_done': true,
      'is_dark_theme': true,
    });
    expect(Get.currentRoute, AppRoutes.home);
    final dark = AppColors.appBackground;
    expect(_scaffoldColor(tester), dark);

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DarkModeTile));
    await tester.pumpAndSettle();

    final scaffolds = tester.widgetList<Scaffold>(
      find.byType(Scaffold, skipOffstage: false),
    );
    expect(scaffolds.length, greaterThanOrEqualTo(4));
    for (final s in scaffolds) {
      expect(s.backgroundColor, AppColors.appBackground);
      expect(s.backgroundColor, isNot(dark));
    }
    expect(PrefService.getBool(PrefService.isDarkTheme), isFalse);
  });

  testWidgets('toggle does not rebuild the app on every frame', (tester) async {
    await startApp(tester, homePrefs);
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DarkModeTile));
    await tester.pump(); // The switch itself.

    var rebuilds = 0;
    debugOnRebuildDirtyWidget = (_, _) => rebuilds++;
    await tester.pump(const Duration(milliseconds: 16));
    debugOnRebuildDirtyWidget = null;
    expect(rebuilds, lessThan(150));
    await tester.pumpAndSettle();
  });
}
