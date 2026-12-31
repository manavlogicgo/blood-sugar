import 'package:blood_sugar_tracker/controllers/premium/premium_controller.dart';
import 'package:blood_sugar_tracker/data/models/paywall_flow_model.dart';
import 'package:blood_sugar_tracker/routes/app_routes.dart';
import 'package:blood_sugar_tracker/services/ad_service/ad_format.dart';
import 'package:blood_sugar_tracker/services/log_event_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'app_harness.dart';

void main() {
  tearDown(resetApp);

  for (final entry in PaywallEntry.values) {
    testWidgets('${entry.name} paywall has its own events', (tester) async {
      final store = <String, Map<String, dynamic>?>{};
      final names = <String>[];
      await startApp(tester, homePrefs);
      LogEventManager.onEvent = (name, params) {
        names.add(name);
        store[name] = params;
      };
      Get.toNamed(AppRoutes.paywall, arguments: entry);
      await tester.pumpAndSettle(const Duration(seconds: 3));
      final own = '${entry.name}_paywall';
      expect(store['${own}_show'], containsPair('flow_source', entry.name));

      final premium = Get.find<PremiumController>();
      final plan = premium.planOf('yearly_pro')!;
      for (final action in ['plan_select', 'continue_click']) {
        LogEventManager.logPaywall(action, premium.planDetails(plan.productId));
      }
      expect(store['${own}_plan_select'], containsPair('plan_id', 'yearly'));
      expect(store['${own}_continue'], containsPair('price', 19.99));

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(store['${own}_close'], containsPair('source', 'system'));
      // The general ones stay, and no other paywall is counted.
      expect(names, containsAll(['paywall_view', 'paywall_close_click']));
      for (final other in PaywallEntry.values) {
        if (other == entry) continue;
        expect(
          names.where((name) => name.startsWith('${other.name}_paywall')),
          isEmpty,
        );
      }
      expect(names.where((name) => name == '${own}_show'), hasLength(1));
    });
  }

  test('splash ad request has its own event', () {
    final names = <String>[];
    LogEventManager.onEvent = (name, _) => names.add(name);
    LogEventManager.trackAdRequest('splash_start', AdFormat.interstitial, 'u');
    expect(names, ['track_ad_request', 'splash_start_ad_request']);
    names.clear();
    LogEventManager.trackAdRequest('home_bottom', AdFormat.banner, 'u');
    expect(names, ['track_ad_request']);
  });

  testWidgets('every way to close the offer and all plans is sent once',
      (tester) async {
    await startApp(tester, homePrefs, remoteConfig: {
      'organic_paywall_flow_v1_0_1': '{"reopen_flow": {"enabled": false}, '
          '"inapp_flow": {"close_button_delay_seconds": 0, '
          '"open_special_offer_on_close": true, '
          '"special_offer_close_button_delay_seconds": 0}}',
    });
    final closed = <String>[];
    LogEventManager.onEvent = (name, params) {
      if (name == 'paywall_view_all_close' ||
          name == 'offer_dialog_dismiss_click') {
        closed.add('$name ${params?['source']}');
      }
    };
    final premium = Get.find<PremiumController>();
    final x = find.byIcon(Icons.close_rounded);
    Future<void> tap(Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> back() async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    Future<void> expectClosed(String event, Future<void> Function() by) async {
      closed.clear();
      await by();
      expect(closed, [event]);
    }

    Get.toNamed(AppRoutes.paywall);
    await tester.pumpAndSettle();
    for (final (source, by) in [
      ('close_button', () => tap(x.last)),
      ('system', back),
      (
        'system',
        () async {
          await tester.tapAt(const Offset(10, 10));
          await tester.pumpAndSettle();
        },
      ),
      (
        'system',
        () async {
          await tester.fling(
            find.text('Choose the plan that fits you best'),
            const Offset(0, 500),
            2000,
          );
          await tester.pumpAndSettle();
        },
      ),
    ]) {
      await tap(find.text('View all plans'));
      await expectClosed('paywall_view_all_close $source', by);
    }
    await back(); // Paywall: the offer opens.
    await expectClosed('offer_dialog_dismiss_click system', back);
    expect(Get.currentRoute, AppRoutes.home);
    for (final (source, button) in [
      ('close_button', x.last),
      ('no_thanks', find.text('Maybe Later')),
    ]) {
      Get.toNamed(AppRoutes.paywall);
      await tester.pumpAndSettle();
      await tap(x);
      await expectClosed('offer_dialog_dismiss_click $source', () => tap(button));
    }

    // Buying is no dismissal.
    closed.clear();
    Get.toNamed(AppRoutes.paywall);
    await tester.pumpAndSettle();
    await tap(find.text('View all plans'));
    premium.isPremium.value = true;
    await tester.pumpAndSettle();
    premium.isPremium.value = false;
    await tester.pumpAndSettle();
    await tap(x);
    expect(find.text('Maybe Later'), findsOneWidget);
    premium.isPremium.value = true;
    await tester.pumpAndSettle();
    expect(find.text('Maybe Later'), findsNothing);
    expect(closed, isEmpty);
  });
}
