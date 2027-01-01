import 'package:blood_sugar_tracker/constant/app_strings.dart';
import 'package:blood_sugar_tracker/controllers/language/language_controller.dart';
import 'package:blood_sugar_tracker/controllers/premium/premium_controller.dart';
import 'package:blood_sugar_tracker/routes/app_routes.dart';
import 'package:blood_sugar_tracker/services/remote_config_service.dart';
import 'package:blood_sugar_tracker/ui/premium/paywall_screen.dart';
import 'package:blood_sugar_tracker/ui/premium/premium_card.dart';
import 'package:blood_sugar_tracker/ui/premium/premium_offer_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'app_harness.dart';
import 'published_config.dart';

/// The in-app paywall with [flow], and none before home.
Map<String, String> inappFlow(String flow) => {
      'organic_paywall_flow_v1_0_1': '{"onboarding_flow": {"enabled": false}, '
          '"reopen_flow": {"enabled": false}, "inapp_flow": {$flow}}',
    };

const offerOnClose = '"close_button_delay_seconds": 0, '
    '"open_special_offer_on_close": true';

void main() {
  tearDown(resetApp);

  testWidgets('settings card opens paywall, every close shows the offer',
      (tester) async {
    await startApp(
      tester,
      homePrefs,
      remoteConfig: inappFlow(offerOnClose),
    );
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PremiumCard));
    await tester.pumpAndSettle();
    expect(find.byType(PaywallScreen), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(PremiumOfferDialog), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text(AppStrings.noThanks.tr));
    await tester.pumpAndSettle();
    expect(find.byType(PremiumOfferDialog), findsNothing);
    expect(Get.currentRoute, AppRoutes.home);

    // Again on the same day.
    Get.toNamed(AppRoutes.paywall);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(PremiumOfferDialog), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text(AppStrings.noThanks.tr));
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.home);
  });

  testWidgets('X of the offer comes after its delay, or never', (tester) async {
    final offerClose = find.descendant(
      of: find.byType(PremiumOfferDialog),
      matching: find.byIcon(Icons.close_rounded),
    );
    Future<void> openOffer() async {
      Get.toNamed(AppRoutes.paywall);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.byType(PremiumOfferDialog), findsOneWidget);
    }

    await startApp(
      tester,
      homePrefs,
      remoteConfig: inappFlow(
        '$offerOnClose, "special_offer_close_button_delay_seconds": 3',
      ),
    );
    await openOffer();
    expect(offerClose, findsNothing);
    // Nothing else closes it before that.
    await tester.tap(find.text(AppStrings.noThanks.tr));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(PremiumOfferDialog), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(offerClose, findsOneWidget);
    await tester.tap(offerClose);
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.home);

    // After the delay the others work as well.
    for (final close in [
      () => tester.tap(find.text(AppStrings.noThanks.tr)),
      tester.binding.handlePopRoute,
    ]) {
      await openOffer();
      await tester.pump(const Duration(seconds: 3));
      await close();
      await tester.pumpAndSettle();
      expect(find.byType(PremiumOfferDialog), findsNothing);
      expect(Get.currentRoute, AppRoutes.home);
    }

    RemoteConfigService.testValues = {
      ...publishedPaywall,
      ...inappFlow(
      '$offerOnClose, "special_offer_show_close_button": false',
      ),
    };
    await openOffer();
    await tester.pump(const Duration(seconds: 5));
    expect(offerClose, findsNothing);
    await tester.tap(find.text(AppStrings.noThanks.tr));
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.home);
  });

  testWidgets('buying from the offer shows the premium state', (tester) async {
    await startApp(
      tester,
      homePrefs,
      remoteConfig: inappFlow(offerOnClose),
    );
    Get.toNamed(AppRoutes.paywall);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    Get.find<PremiumController>().isPremium.value = true;
    await tester.pumpAndSettle();
    expect(find.byType(PremiumOfferDialog), findsNothing);
    expect(find.text(AppStrings.manageSubscription.tr), findsOneWidget);
  });

  testWidgets('tapping a language selects it', (tester) async {
    await startApp(tester, {});
    expect(Get.currentRoute, AppRoutes.language);
    await tester.tap(find.text('Español'));
    await tester.pumpAndSettle();
    // Confirming calls GetX updateLocale, which the test binding rejects.
    expect(Get.find<LanguageController>().selectedCode.value, 'es');
  });
}
