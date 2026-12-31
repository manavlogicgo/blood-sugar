import 'package:blood_sugar_tracker/constant/app_strings.dart';
import 'package:blood_sugar_tracker/controllers/home/home_controller.dart';
import 'package:blood_sugar_tracker/routes/app_routes.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'app_harness.dart';

const blog = 'https://blood-sugar-diabetes-app.blogspot.com/2026/12';
const terms = '$blog/terms-conditions.html';
const privacy = '$blog/privacy-policy.html';

void main() {
  tearDown(resetApp);

  testWidgets('terms and privacy open from settings, paywall and all plans',
      (tester) async {
    final opened = <String>[];
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      opened.add((call.arguments as Map)['url'] as String);
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await startApp(tester, homePrefs);

    Future<void> expectLinks(String termsText, String privacyText) async {
      opened.clear();
      for (final text in [termsText, privacyText]) {
        final link = find.text(text).last;
        await tester.ensureVisible(link);
        await tester.pumpAndSettle();
        await tester.tap(link);
        await tester.pumpAndSettle();
      }
      expect(opened, [terms, privacy]);
    }

    Get.find<HomeController>().changeTab(2);
    await tester.pumpAndSettle();
    await expectLinks(AppStrings.termsOfUse.tr, AppStrings.privacyPolicy.tr);

    Get.toNamed(AppRoutes.paywall);
    await tester.pumpAndSettle();
    await expectLinks('Terms of Use', 'Privacy Policy');

    await tester.tap(find.text('View all plans'));
    await tester.pumpAndSettle();
    await expectLinks('Terms of Use', 'Privacy Policy');
  });
}
