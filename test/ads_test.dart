import 'dart:async';
import 'dart:convert';

import 'package:blood_sugar_tracker/constant/app_strings.dart';
import 'package:blood_sugar_tracker/controllers/premium/premium_controller.dart';
import 'package:blood_sugar_tracker/controllers/tracker/tracker_controller.dart';
import 'package:blood_sugar_tracker/data/models/blood_sugar_record_model.dart';
import 'package:blood_sugar_tracker/routes/app_routes.dart';
import 'package:blood_sugar_tracker/services/ad_service/ad_format.dart';
import 'package:blood_sugar_tracker/services/ad_service/ad_helper.dart';
import 'package:blood_sugar_tracker/services/ad_service/ad_label_key.dart';
import 'package:blood_sugar_tracker/services/ad_service/ad_managers/revenue_threshold_manager.dart';
import 'package:blood_sugar_tracker/services/ad_service/ad_services.dart';
import 'package:blood_sugar_tracker/services/ad_service/consent_service.dart';
import 'package:blood_sugar_tracker/services/ad_service/dynamic_ad_widget.dart';
import 'package:blood_sugar_tracker/services/log_event_manager.dart';
import 'package:blood_sugar_tracker/services/firebase_service.dart';
import 'package:blood_sugar_tracker/services/remote_config_service.dart';
import 'package:blood_sugar_tracker/ui/splash/splash_full_native_ad_screen.dart';
import 'package:blood_sugar_tracker/utils/pref_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
// The ads SDK is replaced at its channel, which is not public.
// ignore: implementation_imports
import 'package:google_mobile_ads/src/ad_instance_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_harness.dart';
import 'published_config.dart';

/// Ads settings with everything off that a test does not ask for.
Map<String, String> adsConfig(
  Map<String, Object> placements, [
  Map<String, Object> global = const {},
]) =>
    {
      ...noPaywallBeforeHome,
      'organic_ads_v1_0_1': jsonEncode({
        'show_ads': true,
        ...global,
        'ads_data': {
          for (final label in ADLabelKey.placements.keys)
            // The next page is set inside its onboarding page.
            if (!label.endsWith('_next_page'))
              label: {'enable_ads': false},
          ...placements,
        },
      }),
    };

/// Stands in for the native ads SDK: answers load and show calls.
class FakeAdsSdk {
  FakeAdsSdk(this.tester) {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(instanceManager.channel, _onCall);
    // Ad views are Android views.
    messenger.setMockMethodCallHandler(
      SystemChannels.platform_views,
      (_) async => null,
    );
    addTearDown(() {
      messenger.setMockMethodCallHandler(instanceManager.channel, null);
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
    });
    LogEventManager.onEvent = (name, params) {
      events.add(name);
      paramsOf[name] = params ?? const {};
    };
    ConsentService.canRequestAds = true;
  }

  final WidgetTester tester;
  final events = <String>[];
  final paramsOf = <String, Map<String, dynamic>>{};

  /// Unit IDs in the order they were requested.
  final requested = <String>[];
  final unitsWithoutAd = <String>{};
  int lastAdId = -1;

  Iterable<String> get adEvents => events.where((e) => e.contains('ad'));

  Future<Object?> _onCall(MethodCall call) async {
    if (call.method.startsWith('load')) {
      final args = call.arguments as Map;
      lastAdId = args['adId'] as int;
      final unit = args['adUnitId'] as String;
      requested.add(unit);
      final id = lastAdId;
      Future.microtask(
        () => unitsWithoutAd.contains(unit)
            ? send(id, 'onAdFailedToLoad', {
                'loadAdError': LoadAdError(3, 'ads', 'No fill', null),
              })
            : send(id, 'onAdLoaded'),
      );
    } else if (call.method == 'showAdWithoutView') {
      final id = (call.arguments as Map)['adId'] as int;
      Future.microtask(() => send(id, 'onAdShowedFullScreenContent'));
    }
    return null;
  }

  Future<void> send(
    int adId,
    String event, [
    Map<String, Object?> extra = const {},
  ]) =>
      tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        instanceManager.channel.name,
        instanceManager.channel.codec.encodeMethodCall(
          MethodCall('onAdEvent', {
            'adId': adId,
            'eventName': event,
            ...extra,
          }),
        ),
        (_) {},
      );

  Future<void> pump() async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> closeAd() async {
    await send(lastAdId, 'onAdDismissedFullScreenContent');
    await pump();
  }
}

void main() {
  tearDown(resetApp);

  Future<void> useConfig(
    Map<String, String> config, {
    int appOpens = 5,
  }) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({'app_open_count': appOpens});
    await PrefService.init();
    RemoteConfigService.testValues = config;
    ConsentService.canRequestAds = true;
  }

  test('Remote Config decides type, design, position and unit IDs', () async {
    await useConfig(
      adsConfig({
        'history_bottom_ad': {
          'adsType': 'banner',
          'layout': 'collapsible',
          'position': 'top',
          'ad_unit_list': ['a', 'b'],
          'ad_unit_id': 'c',
        },
        'settings_middle_ad': {'adsType': 'native_large'},
        'home_bottom': {'position': 'middle'},
      }, {
        'native_ad_list': ['shared'],
      }),
    );
    const history = ADLabelKey.historyBottomAd;
    expect(ADHelper.formatOf(history), AdFormat.banner);
    expect(ADHelper.bannerType(history), 'collapsible');
    expect(ADHelper.positionOf(history), AdPosition.top);
    expect(ADHelper.adUnitIds(history), ['a', 'b', 'c']);

    const settings = ADLabelKey.settingsMiddleAd;
    expect(ADHelper.nativeVariant(settings), NativeAdVariant.large);
    expect(ADHelper.positionOf(settings), AdPosition.middle);
    expect(ADHelper.adUnitIds(settings), ['shared']);
    // Home has no middle position: stays at its default.
    expect(ADHelper.positionOf(ADLabelKey.homeBottom), AdPosition.bottom);
  });

  test('fallback switch, force on back buttons and layout are used', () async {
    await useConfig(adsConfig({
      'splash_start': {
        'adsType': 'interstitial',
        'fallbacks': [
          {'enable': false, 'ads_type': 'app_open', 'priority': 1},
          {
            'enable': true,
            'ads_type': 'full_native',
            'enable_ads_returning': true,
            'priority': 2,
          },
        ],
      },
      // The banner size does not decide the native design.
      'home_bottom': {'adsType': 'native_large', 'layout': 'adaptive'},
      'history_bottom_ad': {'adsType': 'native_large', 'layout': 'small'},
      'record_bottom_ad': {'enabled': false, 'enable_ads_returning': true},
    }));
    expect(
      ADHelper.fullScreenSteps('splash_start').map((step) => step.format),
      [AdFormat.interstitial, AdFormat.native],
    );
    expect(ADHelper.nativeVariant('home_bottom'), NativeAdVariant.large);
    expect(ADHelper.nativeVariant('history_bottom_ad'), NativeAdVariant.small);
    expect(ADHelper.isAdEnable('record_bottom_ad'), isFalse);
  });

  testWidgets('back buttons: off, and force_ad of the placement',
      (tester) async {
    final sdk = FakeAdsSdk(tester);
    await startApp(
      tester,
      {...homePrefs, 'app_open_count': 5},
      remoteConfig: adsConfig({
        'back_home_button_ad': {
          'adsType': 'interstitial',
          'force_ad': true,
          'buttons': {
            'unit_back': {'enable': true, 'force_ad': false},
            'feedback_back': {'enable': false, 'force_ad': true},
          },
        },
      }),
    );
    Get.toNamed(AppRoutes.feedback);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await sdk.pump();
    expect(sdk.requested, isEmpty);
    expect(Get.currentRoute, AppRoutes.home);

    Get.toNamed(AppRoutes.unit);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await sdk.pump();
    expect(sdk.requested, hasLength(1));
    await sdk.closeAd();
    await sdk.pump();
    expect(Get.currentRoute, AppRoutes.home);
  });

  testWidgets('paywall close ad: chosen type, first close only',
      (tester) async {
    final sdk = FakeAdsSdk(tester);
    Map<String, String> config(String inapp) => {
          ...adsConfig({}, {
            'open_app_ad_list': ['open'],
            'inter_ad_list': ['inter'],
          }),
          'organic_paywall_flow_v1_0_1':
              '{"onboarding_flow": {"enabled": false}, '
                  '"reopen_flow": {"enabled": false}, "inapp_flow": '
                  '{"close_button_delay_seconds": 0, $inapp}}',
        };
    Future<void> openAndClose() async {
      Get.toNamed(AppRoutes.paywall);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.close_rounded));
      await sdk.pump();
    }

    await startApp(
      tester,
      {...homePrefs, 'app_open_count': 5},
      remoteConfig: config(
        '"ads_on_close": false, "ads_on_close_first_time": true, '
        '"ad_type": "app_open"',
      ),
    );
    await openAndClose();
    expect(sdk.requested, ['open']);
    await sdk.closeAd();
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.home);

    // The first close is used up.
    await openAndClose();
    await tester.pumpAndSettle();
    expect(sdk.requested, ['open']);
    expect(Get.currentRoute, AppRoutes.home);

    RemoteConfigService.testValues =
        config('"ads_on_close": true, "ad_type": "interstitial"');
    await openAndClose();
    expect(sdk.requested, ['open', 'inter']);
    await sdk.closeAd();
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.home);
  });

  testWidgets('published: every back button counts for the global rules',
      (tester) async {
    final sdk = FakeAdsSdk(tester);
    for (final key in [
      'organic_ads_v1_0_1',
      'meta_ads_v1_0_1',
      'marketing_ads_v1_0_1',
      'test_ads',
    ]) {
      final data = published(key)['ads_data'] as Map;
      final back = data['back_home_button_ad'] as Map;
      expect((back['buttons'] as Map).values.map((b) => b['enable']).toSet(), {
        true,
      });
    }
    final config = published('organic_ads_v1_0_1')..['show_ads'] = true;
    // Its ad would start the gap.
    (config['ads_data'] as Map)['splash_start'] = {'enable_ads': false};
    await startApp(
      tester,
      {...homePrefs, 'app_open_count': 5},
      remoteConfig: {
        ...noPaywallBeforeHome,
        'organic_ads_v1_0_1': jsonEncode(config),
      },
      settle: false,
    );
    for (var i = 0; i < 20 && Get.currentRoute != AppRoutes.home; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    await sdk.pump();
    expect(Get.currentRoute, AppRoutes.home);
    final interstitial = (config['inter_ad_list'] as List).single;
    final clicks = config['user_click_counter'] as int;
    const screens = [AppRoutes.unit, AppRoutes.feedback];
    for (var click = 1; click <= clicks; click++) {
      Get.toNamed(screens[click % 2]);
      await sdk.pump();
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await sdk.pump();
      expect(
        sdk.requested.where((unit) => unit == interstitial),
        hasLength(click == clicks ? 1 : 0),
        reason: 'back $click',
      );
    }
    await sdk.closeAd();
    expect(Get.currentRoute, AppRoutes.home);
  });

  testWidgets('back buttons count their own clicks and gap', (tester) async {
    final sdk = FakeAdsSdk(tester);
    Map<String, String> config({required int gap}) => adsConfig({
          'back_home_button_ad': {
            'user_click_counter': 2,
            'interstitial_min_gap_seconds': gap,
            'buttons': {
              'unit_back': {'enable': true},
              'feedback_back': {'enable': true},
            },
          },
          'home_bottom_nav_tap': {'enable_ads': true},
        }, {
          'user_click_counter': 3,
          'interstitial_min_gap_seconds': 0,
        });
    await startApp(
      tester,
      {...homePrefs, 'app_open_count': 5},
      remoteConfig: config(gap: 3600),
    );
    Future<void> back(String route, {required int ads}) async {
      Get.toNamed(route);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await sdk.pump();
      expect(sdk.requested, hasLength(ads), reason: route);
    }

    Future<void> tapTab(IconData icon, {required int ads}) async {
      await tester.tap(find.byIcon(icon));
      await sdk.pump();
      expect(sdk.requested, hasLength(ads));
    }

    // All back buttons share one counter, apart from the other taps.
    await tapTab(Icons.settings_outlined, ads: 0);
    await back(AppRoutes.feedback, ads: 0);
    await tapTab(Icons.menu_book_outlined, ads: 0);
    await back(AppRoutes.unit, ads: 1);
    await sdk.closeAd();
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.home);

    // Enough clicks, but its own gap is not over. The third tab tap shows.
    await back(AppRoutes.unit, ads: 1);
    await back(AppRoutes.unit, ads: 1);
    await tapTab(Icons.settings_outlined, ads: 2);
    await sdk.closeAd();
    await tester.pumpAndSettle();

    RemoteConfigService.testValues = config(gap: 0);
    await back(AppRoutes.feedback, ads: 3);
    await sdk.closeAd();
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.home);
  });

  test('ad revenue gives an event each time the amount is reached', () async {
    const key = 'repeatable_lifetime_revenue_values';
    await useConfig({key: '0.01'});
    expect(RevenueThresholdManager.add(0.004, AdFormat.native), isNull);
    expect(RevenueThresholdManager.add(0.004, AdFormat.native), isNull);
    final first = RevenueThresholdManager.add(0.004, AdFormat.native)!;
    expect(first.event, 'Total_Ads_Revenue_0_01');
    expect(first.value, closeTo(0.012, 1e-9));
    expect(first.params, {
      'total_session_ad_value': first.value,
      'ad_impression_count': 3,
      'rewarded_count': 0,
      'interstitial_count': 0,
      'app_open_count': 0,
      'banner_count': 3,
      'session_duration': isA<int>(),
      'triggered_milestone': 0.01,
      'total_lifetime_revenue': first.value,
      'revenue_updated_time': isA<int>(),
    });
    // Nothing is dropped on the way to Firebase.
    expect(FirebaseService.analyticsParams(first.params), hasLength(10));

    // Starts again from zero; one good ad is enough.
    expect(RevenueThresholdManager.add(0.004, AdFormat.native), isNull);
    final second = RevenueThresholdManager.add(0.05, AdFormat.appOpen)!;
    expect(second.value, closeTo(0.054, 1e-9));
    // Counts and the lifetime sum go on.
    expect(second.params['ad_impression_count'], 5);
    expect(second.params['app_open_count'], 1);
    expect(second.params['total_lifetime_revenue'], closeTo(0.066, 1e-9));

    // Yesterday's rest does not count.
    await PrefService.setValue(PrefService.adRevenueDate, '2020-01-01');
    await PrefService.setValue(PrefService.adRevenueToday, 0.009);
    expect(RevenueThresholdManager.add(0.004, AdFormat.native), isNull);

    for (final (raw, amount) in [
      ('0.012', 0.012),
      ('1', 1.0),
      ('', 0.01),
      ('0', 0.01),
      ('[0.5]', 0.01),
    ]) {
      RemoteConfigService.testValues = {key: raw};
      expect(RemoteConfigService.revenueMilestone, amount, reason: raw);
    }
    RemoteConfigService.testValues = {key: '1'};
    expect(RevenueThresholdManager.add(2, AdFormat.native)!.event, 'Total_Ads_Revenue_1');
  });

  test('new and returning users can have different ads', () async {
    final config = adsConfig({
      'splash_start': {
        'adsType': 'interstitial',
        'enable_ads_first_time': false,
        'enable_ads_returning': true,
        'fallbacks': [
          {'ads_type': 'full_native', 'priority': 2, 'ad_unit_id': 'n'},
          {'ads_type': 'app_open', 'priority': 1, 'ad_unit_id': 'o'},
          {'ads_type': 'interstitial', 'priority': 3, 'enable_ads': false},
        ],
      },
    });
    List<AdFormat> formats() => [
          for (final step in ADHelper.fullScreenSteps(ADLabelKey.splashStart))
            step.format,
        ];
    await useConfig(config, appOpens: 1);
    expect(formats(), [AdFormat.appOpen, AdFormat.native]);
    await useConfig(config);
    expect(
      formats(),
      [AdFormat.interstitial, AdFormat.appOpen, AdFormat.native],
    );
    await PrefService.setValue(PrefService.isPremium, true);
    expect(formats(), isEmpty);
  });

  for (final owns in [true, false]) {
    testWidgets(
        owns
            ? 'premium after a reinstall: not one ad is even requested'
            : 'the same without premium does show ads', (tester) async {
      final sdk = FakeAdsSdk(tester);
      await startApp(
        tester,
        {...homePrefs, 'app_open_count': 5},
        ownsPremium: owns,
        // Slower than the shortest splash.
        playAnswersAfter: const Duration(seconds: 3),
        settle: false,
        remoteConfig: adsConfig({
          'splash_start': {'ad_unit_id': 'splash'},
          'home_bottom': {'adsType': 'banner', 'layout': 'standard'},
          'record_save_ad': {'force_ad': true, 'ad_unit_id': 'save'},
        }),
      );
      expect(sdk.requested, isEmpty); // Google Play has not answered yet.
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      if (!owns) {
        expect(sdk.requested, contains('splash'));
        await sdk.send(sdk.lastAdId, 'onAdDismissedFullScreenContent');
        await tester.pumpAndSettle();
        return;
      }
      expect(Get.currentRoute, AppRoutes.home);
      await ADService.showInterstitial(ADLabelKey.recordSaveAd);
      expect(await ADService.showPaywallCloseAd('interstitial'), isFalse);
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
      expect(sdk.requested, isEmpty);
      expect(find.byType(AdWidget), findsNothing);
    });
  }

  testWidgets('interstitial: counter, unit order and every event',
      (tester) async {
    final sdk = FakeAdsSdk(tester);
    await startApp(
      tester,
      {...homePrefs, 'app_open_count': 5},
      remoteConfig: adsConfig({
        'record_save_ad': {
          'user_click_counter': 2,
          'interstitial_min_gap_seconds': 600,
          'ad_unit_list': ['empty', 'good'],
        },
      }),
    );
    sdk.unitsWithoutAd.add('empty');
    var continued = 0;
    void tap() => ADService.showInterstitial(
          ADLabelKey.recordSaveAd,
          onComplete: () => continued++,
        );

    tap();
    await sdk.pump();
    expect(continued, 1);
    expect(sdk.requested, isEmpty);

    sdk.events.clear();
    tap();
    await sdk.pump();
    expect(continued, 1, reason: 'waits for the ad to be closed');
    expect(sdk.requested, ['empty', 'good']);
    await sdk.send(sdk.lastAdId, 'onAdClicked');
    await sdk.send(sdk.lastAdId, 'onPaidEvent', {
      'valueMicros': 120000,
      'precision': 3,
      'currencyCode': 'USD',
    });
    // Taichi event, with the same money.
    final taichi = sdk.paramsOf['Total_Ads_Revenue_0_01']!;
    expect(taichi, containsPair('value', 0.12));
    expect(taichi, containsPair('currency', 'USD'));
    expect(taichi, containsPair('interstitial_count', 1));
    expect(taichi, hasLength(12));
    await sdk.closeAd();
    expect(continued, 2);
    expect(sdk.adEvents, [
      'track_ad_request',
      'inter_ad_fail_to_load',
      'record_save_ad_failed',
      'ad_failed',
      'track_ad_request',
      'track_ad_matched_request',
      'inter_ad_load',
      'record_save_ad_load',
      'ad_load',
      'inter_ad_show',
      'record_save_ad_show',
      'ad_show',
      'inter_ad_click',
      'record_save_ad_click',
      'ads_click',
      'ad_impression',
      'inter_ad_close',
      'record_save_ad_close',
      'ad_close',
    ]);
    expect(sdk.paramsOf['ad_failed']!['error'], '3: No fill');
    expect(sdk.paramsOf['ad_impression'], containsPair('ad_unit_id', 'good'));
    expect(PrefService.getInt(PrefService.interDailyCount), 1);

    // Enough taps again, but the 10 minutes are not over.
    tap();
    tap();
    await sdk.pump();
    expect(continued, 4);
    expect(sdk.requested, hasLength(2));
  });

  testWidgets('daily cap stops interstitials', (tester) async {
    final sdk = FakeAdsSdk(tester);
    await startApp(
      tester,
      {
        ...homePrefs,
        'inter_daily_date': DateTime.now().toIso8601String().substring(0, 10),
        'inter_daily_count': 3,
      },
      remoteConfig: adsConfig(
        {'record_save_ad': <String, Object>{}},
        {'interstitial_daily_cap': 3, 'user_click_counter': 1},
      ),
    );
    ADService.showInterstitial(ADLabelKey.recordSaveAd);
    await sdk.pump();
    expect(sdk.requested, isEmpty);
  });

  testWidgets('home banner is below the tabs, above the system bar',
      (tester) async {
    final sdk = FakeAdsSdk(tester);
    tester.view.viewPadding = const FakeViewPadding(bottom: 72);
    tester.view.padding = const FakeViewPadding(bottom: 72);
    await startApp(
      tester,
      {...homePrefs, 'app_open_count': 5},
      remoteConfig: adsConfig({
        'home_bottom': {'adsType': 'banner', 'layout': 'standard'},
      }),
    );
    await sdk.pump();
    final screen = tester.getRect(find.byType(MaterialApp));
    final tabs = tester.getRect(find.byType(BottomNavigationBar));
    final ad = tester.getRect(find.byType(AdWidget));
    expect(ad.top, tabs.bottom + 6);
    expect(ad.bottom, screen.bottom - 24);

    // Without the ad the tabs take its place again.
    Get.find<PremiumController>().isPremium.value = true;
    await tester.pumpAndSettle();
    expect(find.byType(AdWidget), findsNothing);
    expect(
      tester.getRect(find.byType(BottomNavigationBar)).bottom,
      screen.bottom - 24,
    );
  });

  testWidgets('range screen: ad below "Before a meal", help box at the top',
      (tester) async {
    final sdk = FakeAdsSdk(tester);
    await startApp(
      tester,
      {...homePrefs, 'app_open_count': 5},
      remoteConfig: adsConfig({
        'target_range_bottom_ad': {
          'adsType': 'native_medium',
          'position': 'middle',
        },
      }),
    );
    Get.toNamed(AppRoutes.editTargetRange);
    await sdk.pump();
    double top(String key) => tester.getRect(find.text(key.tr)).top;
    final ad = tester.getRect(find.byType(AdWidget));
    expect(ad.top, greaterThan(top(AppStrings.condBeforeMeal)));
    expect(ad.bottom, lessThan(top(AppStrings.condAfterMeal1h)));

    // Scrolled away and back it is still the same ad.
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -3000));
    await sdk.pump();
    await tester.drag(find.byType(Scrollable).last, const Offset(0, 3000));
    await sdk.pump();
    expect(sdk.requested, hasLength(1));

    final screen = tester.getRect(find.byType(MaterialApp));
    await tester.tap(find.byIcon(Icons.help_outline_rounded));
    await sdk.pump();
    final box = tester.getRect(
      find
          .ancestor(
            of: find.text(AppStrings.targetRangeInfo.tr),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(box.left, 16);
    expect(box.right, screen.right - 16);
    expect(box.bottom, lessThan(screen.height * 0.3));
    await tester.tap(find.text(AppStrings.gotIt.tr));
    await sdk.pump();
    expect(find.text(AppStrings.targetRangeInfo.tr), findsNothing);
  });

  testWidgets('native ad inside a screen logs load, show and click',
      (tester) async {
    final sdk = FakeAdsSdk(tester);
    await startApp(
      tester,
      {...homePrefs, 'app_open_count': 5},
      remoteConfig: adsConfig({
        'history_bottom_ad': {'adsType': 'native_medium', 'ad_unit_id': 'n'},
      }),
    );
    // An empty history has no ad and requests none.
    Get.toNamed(AppRoutes.history);
    await sdk.pump();
    await tester.pump(const Duration(seconds: 40));
    expect(find.text(AppStrings.noRecordsFound.tr), findsOneWidget);
    expect(sdk.requested, isEmpty);
    expect(find.byType(DynamicAdWidget), findsNothing);
    final records = Get.find<TrackerController>().records;
    final record = BloodSugarRecordModel(
      id: '1',
      valueMgDl: 100,
      condition: SugarCondition.defaultCondition,
      dateTime: DateTime.now(),
    );
    records.add(record);
    await sdk.pump();
    expect(sdk.requested, ['n']);
    expect(find.byType(AdWidget), findsOneWidget);
    expect(tester.getSize(find.byType(AdWidget)).height, 120);
    // Loaded is not shown: that needs an impression.
    expect(sdk.events, contains('native_ad_load'));
    expect(sdk.events, isNot(contains('native_ad_show')));
    await sdk.send(sdk.lastAdId, 'onAdImpression');
    await sdk.send(sdk.lastAdId, 'onAdClicked');
    expect(
      sdk.events,
      containsAllInOrder([
        'native_ad_show',
        'history_bottom_ad_show',
        'ad_show',
        'native_ad_click',
        'history_bottom_ad_click',
        'ads_click',
      ]),
    );

    // Refreshes by itself while it is on screen.
    await tester.pump(const Duration(seconds: 30));
    await sdk.pump();
    expect(sdk.requested, ['n', 'n']);
    expect(find.byType(AdWidget), findsOneWidget);

    // The last record was deleted: no ad and no refresh any more.
    records.clear();
    await sdk.pump();
    expect(find.byType(AdWidget), findsNothing);
    await tester.pump(const Duration(seconds: 60));
    await sdk.pump();
    expect(sdk.requested, ['n', 'n']);
  });

  testWidgets('a hidden tab requests no ad, and no fill leaves no gap',
      (tester) async {
    final sdk = FakeAdsSdk(tester)..unitsWithoutAd.add('n');
    await startApp(
      tester,
      {...homePrefs, 'app_open_count': 5},
      remoteConfig: adsConfig({
        'settings_middle_ad': {'position': 'top', 'ad_unit_id': 'n'},
      }),
    );
    expect(sdk.requested, isEmpty);
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump();
    // Visibility is checked every 1.5 seconds.
    await tester.pump(const Duration(seconds: 2));
    await sdk.pump();
    expect(sdk.requested, ['n']);
    expect(find.byType(AdWidget), findsNothing);
    expect(sdk.events, contains('settings_middle_ad_failed'));
    expect(sdk.events, contains('settings_view'));
  });

  testWidgets('onboarding page: own events, then a full native ad',
      (tester) async {
    final sdk = FakeAdsSdk(tester);
    await startApp(
      tester,
      {'is_language_done': true, 'app_open_count': 1},
      remoteConfig: adsConfig({
        'onboarding_1': {
          'adsType': 'native_large',
          'ad_unit_id': 'page',
          'auto_refresh': false,
          'next_page': {
            'enabled': true,
            'adsType': 'full_native',
            'ad_unit_id': 'next',
          },
        },
      }),
    );
    await sdk.pump();
    await sdk.send(sdk.lastAdId, 'onAdImpression');
    expect(
      sdk.events,
      containsAll([
        'onboarding_1_view',
        'onboarding_1_ad_show',
        'onboarding_native_ad_show',
      ]),
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('NEXT'));
    await sdk.pump();
    expect(sdk.requested, ['page', 'next']);
    expect(find.byType(SplashFullNativeAdScreen), findsOneWidget);
    await sdk.send(sdk.lastAdId, 'onAdImpression');
    await tester.tap(find.byIcon(Icons.chevron_right_rounded));
    await sdk.pump();
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.onboarding);
    expect(find.text('Track Trends & Ranges'), findsOneWidget);
    expect(
      sdk.events,
      containsAllInOrder([
        'onboarding_1_next_click',
        'onboarding_1_next_page_ad_load',
        'onboarding_1_next_page_ad_show',
        'onboarding_1_next_page_ad_close',
        'onboarding_2_view',
      ]),
    );
    expect(sdk.events.where((e) => e == 'onboarding_1_view'), hasLength(1));
  });

  for (final openAdShowing in [true, false]) {
    testWidgets('full native ad, app open ad on screen: $openAdShowing',
        (tester) async {
      final sdk = FakeAdsSdk(tester);
      await startApp(
        tester,
        {...homePrefs, 'app_open_count': 5},
        remoteConfig: adsConfig({}),
      );
      final before = sdk.requested.length;
      bool? shown;
      unawaited(
        ADService.showPaywallCloseAd('full_native').then((v) => shown = v),
      );
      // The app open ad comes while the native ad is loading.
      if (openAdShowing) ADService.setFullScreenAdShowing(true);
      await sdk.pump();
      expect(sdk.requested.length, greaterThan(before));
      expect(
        find.byType(SplashFullNativeAdScreen),
        openAdShowing ? findsNothing : findsOneWidget,
      );
      expect(shown, openAdShowing ? isFalse : isNull);
      // The lock still belongs to the ad that is on screen.
      expect(ADService.isFullScreenAdShowing, isTrue);
    });
  }

  testWidgets('app open ad after coming back, but not from a link',
      (tester) async {
    final sdk = FakeAdsSdk(tester);
    await startApp(
      tester,
      {...homePrefs, 'app_open_count': 5},
      remoteConfig: adsConfig({
        'background_open_app': {'adsType': 'app_open', 'ad_unit_id': 'o'},
      }),
    );
    Future<void> leaveAndReturn() async {
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 1600)),
      );
      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await sdk.pump();
    }

    ADService.suppressBackgroundOpenAdFor();
    await leaveAndReturn();
    expect(sdk.requested, isEmpty);

    await leaveAndReturn();
    expect(sdk.requested, ['o']);
    expect(sdk.events, contains('background_open_app_ad_show'));
    await sdk.closeAd();
    expect(sdk.events, contains('open_ad_close'));
  });
}
