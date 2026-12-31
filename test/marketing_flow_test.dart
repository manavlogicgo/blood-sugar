import 'dart:convert';
import 'dart:io';

import 'package:blood_sugar_tracker/controllers/premium/premium_controller.dart';
import 'package:blood_sugar_tracker/data/models/paywall_flow_model.dart';
import 'package:blood_sugar_tracker/routes/app_routes.dart';
import 'package:blood_sugar_tracker/services/ad_service/ad_helper.dart';
import 'package:blood_sugar_tracker/services/ad_service/ad_label_key.dart';
import 'package:blood_sugar_tracker/services/marketing/attribution_service.dart';
import 'package:blood_sugar_tracker/services/remote_config_service.dart';
import 'package:blood_sugar_tracker/ui/premium/premium_offer_dialog.dart';
import 'package:blood_sugar_tracker/utils/pref_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_harness.dart';

void main() {
  tearDown(resetApp);

  test('referrer links give the right source', () {
    const cases = {
      '': InstallSource.organic,
      'utm_source=google-play&utm_medium=organic': InstallSource.organic,
      'utm_source=my_blog&utm_medium=link': InstallSource.organic,
      'utm_source=apps.facebook.com&utm_campaign=fb4a': InstallSource.meta,
      'utm_source=ig&utm_medium=cpc': InstallSource.meta,
      'fbclid=abc': InstallSource.meta,
      'utm_source%3Dapps.instagram.com%26utm_campaign%3Dx': InstallSource.meta,
      'gclid=abc&utm_source=google-play&utm_medium=organic':
          InstallSource.marketing,
      'utm_source=google&utm_medium=cpc': InstallSource.marketing,
      // Values that contain encoded separators must not break the parsing.
      'utm_source=apps.facebook.com&utm_content=%7B%22a%22%3A1%7D%26gclid%3D1':
          InstallSource.meta,
      'utm_source=%E0%A4%A': InstallSource.organic,
    };
    cases.forEach((referrer, source) {
      expect(AttributionService.sourceOf(referrer), source, reason: referrer);
    });
  });

  test('the source is saved once Google Play answers', () async {
    final messenger =
        TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
    const channel = MethodChannel('blood_sugar_tracker/install_referrer');
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
      messenger.setMockMethodCallHandler(channel, null);
    });
    SharedPreferences.setMockInitialValues({});
    await PrefService.init();
    var calls = 0;

    messenger.setMockMethodCallHandler(channel, (_) async {
      calls++;
      throw PlatformException(code: 'unavailable');
    });
    await AttributionService.resolve();
    expect(PrefService.getString(PrefService.installSource), isEmpty);

    messenger.setMockMethodCallHandler(channel, (_) async {
      calls++;
      return 'utm_source=apps.facebook.com';
    });
    await AttributionService.resolve();
    await AttributionService.resolve();
    expect(PrefService.getString(PrefService.installSource), 'meta');
    expect(calls, 2);
  });

  test('each source reads its own settings', () {
    RemoteConfigService.testValues = {
      'meta_ads_v1_0_1':
          '{"show_ads": true, "ads_data": {"home": {"enable_ads": false}}}',
      'marketing_ads_v1_0_1': 'broken {',
      'marketing_paywall_config_v1_0_1':
          '{"plans": ["lifetime", "weekly", "monthly"], '
              '"default_selected_plan": "monthly"}',
    };
    AttributionService.testSource = InstallSource.meta;
    expect(RemoteConfigService.ads.showAds, isTrue);
    expect(RemoteConfigService.ads.adsData['home']!.enableReturning, isFalse);

    AttributionService.testSource = InstallSource.marketing;
    expect(RemoteConfigService.ads.showAds, isFalse);
    final paywall = RemoteConfigService.paywall;
    expect(
      paywall.main.plans.map((p) => p.productId),
      ['lifetime_pro', 'weekly_pro', 'monthly_pro'],
    );
    expect(paywall.main.selectedOf(paywall.main.plans), 'monthly_pro');

    AttributionService.testSource = InstallSource.organic;
    expect(RemoteConfigService.ads.showAds, isFalse);
    expect(RemoteConfigService.paywall.main.plans, isEmpty);
  });

  test('debug builds prefer test_ads, live keys are the fallback', () {
    RemoteConfigService.testValues = {
      'organic_ads_v1_0_1': '{"user_click_counter": 7}',
    };
    expect(RemoteConfigService.ads.userClickCounter, 7);
    RemoteConfigService.testValues = {
      ...RemoteConfigService.testValues,
      'test_ads': '{"user_click_counter": 2}',
    };
    expect(RemoteConfigService.ads.userClickCounter, 2);
  });

  test('the Firebase template has valid settings for every source', () {
    final template = jsonDecode(
      File('remote_config/remote_config_template.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final parameters = <String, dynamic>{
      ...template['parameters'],
      for (final group in template['parameterGroups'].values)
        ...group['parameters'],
    };
    expect(parameters, hasLength(36));

    // Debug builds test with ads on, and only with Google's test units.
    final testAds = parameters.remove('test_ads')['defaultValue']['value'];
    RemoteConfigService.testValues = {'test_ads': testAds as String};
    expect(RemoteConfigService.ads.showAds, isTrue);
    expect(
      RemoteConfigService.ads.adsData.keys,
      unorderedEquals(ADLabelKey.placements.keys),
    );
    expect(testAds, isNot(contains(RegExp('ca-app-pub-(?!3940256099942544)'))));

    // Every key of the template is read by the app.
    final code = [
      for (final folder in ['lib/data/models', 'lib/ui/premium'])
        for (final file in Directory(folder).listSync())
          File(file.path).readAsStringSync(),
    ].join();
    final names = {
      ...ADLabelKey.placements.keys,
      for (final entry in PaywallEntry.values) '${entry.name}_flow',
      'adsName', // Only a note for the reader.
    };
    void checkKeys(Object? json, {bool buttons = false}) {
      if (json is List) json.forEach(checkKeys);
      if (json is! Map) return;
      for (final MapEntry(:key, :value) in json.entries) {
        if (!buttons && !names.contains(key)) {
          expect(code, contains("'$key'"), reason: 'not used: $key');
        }
        checkKeys(value, buttons: key == 'buttons');
      }
    }

    for (final MapEntry(:key, :value) in parameters.entries) {
      if (key == 'list_language') continue;
      checkKeys(jsonDecode(value['defaultValue']['value'] as String));
    }
    RemoteConfigService.testValues = parameters.map(
      (key, p) => MapEntry(key, p['defaultValue']['value'] as String),
    );

    for (final source in InstallSource.values) {
      AttributionService.testSource = source;
      for (final name in [
        'ads',
        'paywall_flow',
        'paywall_config',
        'offer_dialog_config',
      ]) {
        expect(parameters, contains('${source.name}_${name}_v1_0_1'));
      }
      final ads = RemoteConfigService.ads;
      expect(ads.showAds, isFalse);
      expect(ads.adsData.keys, unorderedEquals(ADLabelKey.placements.keys));
      // Unit IDs are only in the shared lists, never inside a placement.
      for (final label in ADLabelKey.placements.keys) {
        expect(ads.adsData[label]!.adUnitIds, isEmpty, reason: label);
        expect(ADHelper.adUnitIds(label), isNotEmpty, reason: label);
      }
      expect(
        ads.adsData['onboarding_1']!.enableFirstTime,
        source != InstallSource.organic,
      );
      final flow = RemoteConfigService.paywallFlow;
      expect(flow[PaywallEntry.onboarding].closeButtonDelaySeconds, 2);
      for (final entry in PaywallEntry.values) {
        expect(flow[entry].adsOnClose, isTrue);
        expect(flow[entry].openOfferOnClose, entry == PaywallEntry.inapp);
      }
    }
  });

  final close = find.byIcon(Icons.close_rounded);

  testWidgets('reopen paywall shows close after the delay, then goes home',
      (tester) async {
    await startApp(tester, homePrefs, remoteConfig: const {});
    expect(Get.currentRoute, AppRoutes.paywall);
    if (close.evaluate().isEmpty) await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    await tester.tap(close);
    await tester.pumpAndSettle();
    expect(find.byType(PremiumOfferDialog), findsNothing);
    expect(Get.currentRoute, AppRoutes.home);
  });

  testWidgets('premium users go straight home', (tester) async {
    await startApp(
      tester,
      {...homePrefs, 'is_premium': true},
      remoteConfig: const {},
      ownsPremium: true,
    );
    expect(Get.currentRoute, AppRoutes.home);
  });

  testWidgets('onboarding opens the paywall only for the chosen source',
      (tester) async {
    AttributionService.testSource = InstallSource.meta;
    await startApp(
      tester,
      {'is_language_done': true},
      remoteConfig: const {
        'meta_paywall_flow_v1_0_1':
            '{"onboarding_flow": {"close_button_delay_seconds": 5}}',
        'organic_paywall_flow_v1_0_1': '{"onboarding_flow": {"enabled": false}}',
      },
    );
    expect(Get.currentRoute, AppRoutes.onboarding);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.selectUnit);
    await tester.tap(find.text('NEXT'));
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.paywall);

    // Neither the button nor system back closes it during the delay.
    expect(close, findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.paywall);
    await tester.pump(const Duration(seconds: 5));
    expect(close, findsOneWidget);
  });

  testWidgets('hard paywall opens up when Play has no plans', (tester) async {
    await startApp(
      tester,
      homePrefs,
      remoteConfig: const {
        'organic_paywall_flow_v1_0_1': '{"reopen_flow": '
            '{"is_hard_paywall": true, "close_button_delay_seconds": 0}}',
      },
    );
    final premium = Get.find<PremiumController>();
    expect(premium.plans, isNotEmpty);
    expect(close, findsNothing);
    premium.plans.clear();
    await tester.pumpAndSettle();
    expect(close, findsOneWidget);
  });

  testWidgets('without the X system back closes, then the redirect is used',
      (tester) async {
    await startApp(
      tester,
      homePrefs,
      remoteConfig: const {
        'organic_paywall_flow_v1_0_1': '{"reopen_flow": '
            '{"show_close_button": false, "close_button_delay_seconds": 0, '
            '"on_close_redirect": "onboarding"}}',
      },
    );
    final premium = Get.find<PremiumController>();
    final plans = premium.plans.toList();
    expect(close, findsNothing);
    premium.plans.clear();
    await tester.pumpAndSettle();
    expect(close, findsOneWidget);
    premium.plans.assignAll(plans);
    await tester.pumpAndSettle();
    expect(close, findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.onboarding);
  });
}
