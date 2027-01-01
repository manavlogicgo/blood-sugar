import 'dart:async';
import 'dart:convert';

import 'package:blood_sugar_tracker/controllers/home/home_controller.dart';
import 'package:blood_sugar_tracker/controllers/premium/premium_controller.dart';
import 'package:blood_sugar_tracker/controllers/tracker/tracker_controller.dart';
import 'package:blood_sugar_tracker/data/models/blood_sugar_record_model.dart';
import 'package:blood_sugar_tracker/data/models/default_notification_config.dart';
import 'package:blood_sugar_tracker/data/models/notification_config_model.dart';
import 'package:blood_sugar_tracker/data/models/premium_plan_model.dart';
import 'package:blood_sugar_tracker/routes/app_routes.dart';
import 'package:blood_sugar_tracker/services/notifications/local_notification_service.dart';
import 'package:blood_sugar_tracker/services/notifications/notification_planner.dart';
import 'package:blood_sugar_tracker/services/notifications/notification_state.dart';
import 'package:blood_sugar_tracker/services/remote_config_service.dart';
import 'package:blood_sugar_tracker/ui/premium/premium_offer_dialog.dart';
import 'package:blood_sugar_tracker/utils/pref_service.dart';
import 'package:blood_sugar_tracker/ui/record/add_edit_record_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_harness.dart';
import 'fake_purchase_service.dart';
import 'published_config.dart';

const keys = [
  'notif_settings',
  'notif_daily_record',
  'notif_export_report',
  'notif_paywall_close',
  'notif_inactive_user',
];

/// As published, with [changes] by key.
Map<String, String> config([Map<String, Map<String, Object?>> changes = const {}]) =>
    {
      for (final key in keys)
        key: jsonEncode({...published(key), ...?changes[key]}),
    };

const off = {'enable': false};

/// Only [key] is on.
Map<String, String> only(String key, [Map<String, Object?> changes = const {}]) =>
    config({
      for (final other in keys.skip(1))
        if (other != key) other: off,
      key: changes,
    });

const paywall = NotificationType.paywallClose;
const daily = NotificationType.dailyRecord;
const inactive = NotificationType.inactiveUser;
const export = NotificationType.exportReport;

void main() {
  // A Wednesday.
  final now = DateTime(2026, 7, 1, 12);

  List<PlannedNotification> plan({
    NotificationState? state,
    DateTime? at,
    bool isPremium = false,
    int recordCount = 0,
    bool hasRecordToday = false,
  }) =>
      NotificationPlanner(
        now: at ?? now,
        state: state ?? (NotificationState()..lastOpen = at ?? now),
        isPremium: isPremium,
        recordCount: recordCount,
        hasRecordToday: hasRecordToday,
      ).plan();

  List<DateTime> times(List<PlannedNotification> list, NotificationType type) =>
      [for (final one in list) if (one.type == type) one.at];

  group('planning', () {
    tearDown(() => RemoteConfigService.testValues = {});

    test('without Remote Config the app has the same values, but no paywall',
        () {
      for (final key in keys) {
        expect(
          defaultNotificationConfig[key],
          key == 'notif_paywall_close' ? isNull : published(key),
        );
      }
      final own = plan(recordCount: 9);
      expect(own.map((one) => one.type).toSet(), {daily, inactive, export});
      RemoteConfigService.testValues = config();
      final remote = plan(recordCount: 9);
      expect(
        [for (final one in own) one.toJson()],
        [for (final one in remote) one.toJson()],
      );
      // A broken value is as good as none; false is really off.
      RemoteConfigService.testValues = {'notif_daily_record': '{"enable": '};
      expect(times(plan(), daily), hasLength(14));
      RemoteConfigService.testValues = {'notif_settings': '{"enable": false}'};
      expect(plan(recordCount: 9), isEmpty);
    });

    test('daily, but not on a day that has a reading', () {
      RemoteConfigService.testValues = only('notif_daily_record');
      final all = times(plan(), daily);
      expect(all, [for (var d = 1; d <= 14; d++) DateTime(2026, 7, d, 20)]);
      expect(
        times(plan(hasRecordToday: true), daily).first,
        DateTime(2026, 7, 2, 20),
      );
      RemoteConfigService.testValues = only('notif_daily_record', {
        'only_if_no_record_today': false,
        'days': ['wed', 'sun'],
        'hour': 18,
        'minute': 30,
      });
      expect(times(plan(hasRecordToday: true), daily).take(3), [
        DateTime(2026, 7, 1, 18, 30),
        DateTime(2026, 7, 5, 18, 30),
        DateTime(2026, 7, 8, 18, 30),
      ]);
    });

    test('inactive after 3, 7 and 14 days, then every week', () {
      RemoteConfigService.testValues = only('notif_inactive_user');
      expect(times(plan(), inactive).take(5), [
        DateTime(2026, 7, 4, 10),
        DateTime(2026, 7, 8, 10),
        DateTime(2026, 7, 15, 10),
        DateTime(2026, 7, 22, 10),
        DateTime(2026, 7, 29, 10),
      ]);
      RemoteConfigService.testValues =
          only('notif_inactive_user', {'repeat_every_days': 0});
      expect(times(plan(), inactive), hasLength(3));
    });

    test('export needs records, stops when used or often enough', () {
      RemoteConfigService.testValues = only('notif_export_report');
      expect(plan(recordCount: 2), isEmpty);
      expect(times(plan(recordCount: 3), export), [DateTime(2026, 7, 1, 18)]);
      final used = NotificationState()..exportUsed = true;
      expect(plan(state: used, recordCount: 3), isEmpty);
      final sent = NotificationState()
        ..lastOpen = now
        ..sentCount[export] = 1
        ..lastSent[export] = DateTime(2026, 6, 30, 12);
      expect(times(plan(state: sent, recordCount: 3), export), [
        DateTime(2026, 7, 3, 12),
      ]);
      sent.sentCount[export] = 3;
      expect(plan(state: sent, recordCount: 3), isEmpty);
    });

    test('quiet hours, gap and the limit of a day', () {
      RemoteConfigService.testValues = config();
      final state = NotificationState()
        ..lastOpen = now
        ..paywall = PlannedNotification(
          type: paywall,
          at: DateTime(2026, 7, 1, 19, 30),
          title: 't',
          body: 'b',
        );
      final all = plan(state: state, recordCount: 5);
      expect(times(all, paywall), [DateTime(2026, 7, 1, 19, 30)]);
      // 2 hours after the paywall one.
      expect(times(all, daily).first, DateTime(2026, 7, 1, 21, 30));
      // That day is full.
      expect(times(all, export).single.isAfter(DateTime(2026, 7, 2)), isTrue);
      for (final one in all) {
        expect(one.at.hour, inInclusiveRange(9, 21));
        expect(
          all.where((o) => o.at.day == one.at.day && o.at.month == one.at.month),
          hasLength(lessThanOrEqualTo(2)),
        );
        for (final other in all) {
          if (other == one) continue;
          expect(one.at.difference(other.at).inMinutes.abs(), greaterThan(119));
        }
      }
      // Late in the evening: next morning, also when planned again at night.
      state.paywall = state.paywall!.movedTo(DateTime(2026, 7, 1, 23));
      expect(times(plan(state: state), paywall), [DateTime(2026, 7, 2, 9)]);
      state.scheduled = [(paywall, DateTime(2026, 7, 2, 9))];
      final night = DateTime(2026, 7, 1, 23, 30);
      state.takeShown(night, allowed: true);
      expect(times(plan(state: state, at: night), paywall), [
        DateTime(2026, 7, 2, 9),
      ]);
    });

    test('switches and premium', () {
      RemoteConfigService.testValues = config({'notif_settings': off});
      expect(plan(recordCount: 5), isEmpty);
      RemoteConfigService.testValues =
          config({'notif_daily_record': {'show_for_premium': false}});
      final all = plan(isPremium: true, recordCount: 5);
      expect(times(all, daily), isEmpty);
      expect(times(all, inactive), isNotEmpty);
    });

    test('shown ones count only when the user could see them', () {
      final state = NotificationState()
        ..scheduled = [(export, now.subtract(const Duration(hours: 1)))];
      expect(state.takeShown(now, allowed: false), isEmpty);
      expect(state.sentCount, isEmpty);
      state.scheduled = [(export, now.subtract(const Duration(hours: 1)))];
      expect(state.takeShown(now, allowed: true), [export]);
      expect(state.sentCount[export], 1);
      expect(state.scheduled, isEmpty);
    });

    test('messages follow what Google Play offers', () {
      RemoteConfigService.testValues = config();
      final planner = NotificationPlanner(
        now: now,
        state: NotificationState(),
        isPremium: false,
        recordCount: 0,
        hasRecordToday: false,
      );
      String? text(PremiumPlanModel plan, int minute) {
        final message = planner.paywallMessage(
          RemoteConfigService.notifPaywallClose,
          plan,
          now.add(Duration(minutes: minute)),
        );
        return message == null ? null : '${message.title} ${message.body}';
      }

      final base = fakePlan('yearly_pro', 19.99, PeriodUnit.year);
      PremiumPlanModel special({int trialDays = 0, IntroOffer? intro}) =>
          PremiumPlanModel(
            product: base.product,
            price: base.price,
            rawPrice: base.rawPrice,
            currencyCode: 'USD',
            period: base.period,
            trialDays: trialDays,
            intro: intro,
          );
      const intro = (
        price: r'$0.99',
        rawPrice: 0.99,
        period: PlanPeriod(1, PeriodUnit.month),
      );
      for (var i = 0; i < 40; i++) {
        final trial = text(special(trialDays: 3), i)!;
        expect(trial, contains('3 days'));
        expect(text(special(intro: intro), i), contains(r'$0.99'));
        final normal = text(base, i)!;
        expect(normal, contains(r'$19.99/year'));
        for (final one in [trial, normal]) {
          expect(one, isNot(contains('{')));
        }
        expect(text(fakePlan('lifetime_pro', 39.99), i), isNull);
      }
    });

    test('broken values do not break anything', () {
      RemoteConfigService.testValues = {
        for (final key in keys)
          key: '{"messages": [1, {"title": "a"}, {"title": "A", "body": "B"}], '
              '"days": "x", "hour": "y", "after_days": [0, "z"], '
              '"after_hours": null, "max_per_day": -5}',
      };
      expect(times(plan(), daily), hasLength(14));
      expect(times(plan(), inactive).first, DateTime(2026, 7, 4, 10));
      expect(NotificationMessage.listOf('x'), isEmpty);
    });

    test('the state survives a restart, broken or not', () async {
      SharedPreferences.setMockInitialValues({});
      await PrefService.init();
      final state = NotificationState()
        ..lastOpen = now
        ..exportUsed = true
        ..paywallCloses = 1
        ..scheduled = [(daily, now)]
        ..closedEarly = (at: now, fromOffer: true)
        ..lastSent[daily] = now
        ..sentCount[daily] = 4
        ..history = [now]
        ..paywall = PlannedNotification(
          type: paywall,
          at: now,
          title: 't',
          body: 'b',
          productId: 'yearly_pro',
          fromOffer: true,
        );
      await state.save();
      final loaded = NotificationState.load();
      expect(loaded.lastOpen, now);
      expect(loaded.exportUsed, isTrue);
      expect(loaded.closedEarly, (at: now, fromOffer: true));
      expect(loaded.scheduled, [(daily, now)]);
      expect(loaded.sentCount[daily], 4);
      expect(loaded.paywall!.toJson(), state.paywall!.toJson());
      await PrefService.setValue(PrefService.notificationState, '{"a": 1}');
      expect(NotificationState.load().lastOpen, isNull);
    });
  });

  group('app', () {
    tearDown(resetApp);

    const channel =
        MethodChannel('dexterous.com/flutter/local_notifications');

    /// Android's planned notifications by id. [launch]: tapped to start the app.
    Map<int, Map<Object?, Object?>> android(
      WidgetTester tester, {
      PlannedNotification? launch,
    }) {
      final planned = <int, Map<Object?, Object?>>{};
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        switch (call.method) {
          case 'initialize':
            return true;
          case 'getNotificationAppLaunchDetails':
            return {
              'notificationLaunchedApp': launch != null,
              if (launch != null)
                'notificationResponse': {
                  'notificationId': 1,
                  'notificationResponseType': 0,
                  'payload': jsonEncode(launch.toJson()),
                },
            };
          case 'cancelAllPendingNotifications':
            planned.clear();
          case 'zonedSchedule':
            final one = call.arguments as Map<Object?, Object?>;
            planned[one['id'] as int] = one;
        }
        return null;
      });
      const permissions =
          MethodChannel('flutter.baseflow.com/permissions/methods');
      messenger.setMockMethodCallHandler(permissions, (call) async => 1);
      addTearDown(() {
        messenger.setMockMethodCallHandler(channel, null);
        messenger.setMockMethodCallHandler(permissions, null);
      });
      return planned;
    }

    Future<void> tap(WidgetTester tester, Object? payload) async {
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(
          MethodCall('didReceiveNotificationResponse', {
            'notificationId': 1,
            'notificationResponseType': 0,
            'payload': payload,
          }),
        ),
        (_) {},
      );
      await tester.pumpAndSettle();
    }

    int count(Map<int, Object?> planned, NotificationType type) => planned.keys
        .where((id) => id >= type.firstId && id < type.firstId + 100)
        .length;

    PlannedNotification one(
      NotificationType type, {
      String? productId,
      bool fromOffer = false,
    }) =>
        PlannedNotification(
          type: type,
          at: DateTime(2026),
          title: 't',
          body: 'b',
          productId: productId,
          fromOffer: fromOffer,
        );

    const always = {
      'notif_settings': {'quiet_start_hour': 0, 'quiet_end_hour': 0},
    };

    testWidgets('a new reading takes away the one of today', (tester) async {
      final planned = android(tester);
      final remote = only('notif_daily_record', {'hour': 23, 'minute': 59});
      remote['notif_settings'] = config(always)['notif_settings']!;
      await startApp(
        tester,
        homePrefs,
        remoteConfig: {...noPaywallBeforeHome, ...remote},
      );
      // Not in the very last minutes of a day.
      final now = DateTime.now();
      if (now.hour == 23 && now.minute > 55) return;
      expect(count(planned, daily), 14);
      final tracker = Get.find<TrackerController>();
      await tracker.addRecord(
        valueMgDl: 100,
        condition: SugarCondition.values.first,
        dateTime: DateTime.now(),
      );
      await tester.pumpAndSettle();
      expect(count(planned, daily), 13);
      // Nothing about the reading itself.
      expect(jsonEncode(planned.values.toList()), isNot(contains('100')));
      await tracker.deleteRecord(tracker.records.single.id);
      await tester.pumpAndSettle();
      expect(count(planned, daily), 14);
    });

    testWidgets('taps open the right screen', (tester) async {
      android(tester);
      await startApp(
        tester,
        homePrefs,
        remoteConfig: {...noPaywallBeforeHome, ...config()},
      );
      await tap(tester, 'broken');
      await tap(tester, jsonEncode(one(export).toJson()));
      expect(Get.find<HomeController>().currentIndex.value, 2);
      await tap(tester, jsonEncode(one(daily).toJson()));
      expect(Get.currentRoute, AppRoutes.addEditRecord);
      // Nothing was written there yet.
      await tap(tester, jsonEncode(one(export).toJson()));
      expect(Get.currentRoute, AppRoutes.home);
      expect(Get.find<HomeController>().currentIndex.value, 2);
      await tap(tester, jsonEncode(one(daily).toJson()));
      await tap(tester, jsonEncode(one(daily).toJson()));
      expect(find.byType(AddEditRecordScreen), findsOneWidget);
      // Nothing being written is lost.
      await tester.enterText(find.byType(TextField).first, '123');
      await tap(tester, jsonEncode(one(export).toJson()));
      expect(Get.currentRoute, AppRoutes.addEditRecord);
      expect(find.text('123'), findsOneWidget);
      Get.back();
      await tester.pumpAndSettle();
      // A sheet on top may hold something chosen.
      await tap(tester, jsonEncode(one(daily).toJson()));
      await tester.tap(find.byIcon(Icons.edit_rounded).first);
      await tester.pumpAndSettle();
      await tap(tester, jsonEncode(one(export).toJson()));
      expect(find.byType(AddEditRecordScreen), findsOneWidget);
      Get.until((route) => route.isFirst);
      await tester.pumpAndSettle();
      // The same for feedback.
      Get.toNamed(AppRoutes.feedback);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Good');
      await tap(tester, jsonEncode(one(export).toJson()));
      expect(Get.currentRoute, AppRoutes.feedback);
      await tester.enterText(find.byType(TextField), '');
      await tap(tester, jsonEncode(one(export).toJson()));
      expect(Get.currentRoute, AppRoutes.home);
      await tap(
        tester,
        jsonEncode(one(paywall, productId: 'weekly_pro').toJson()),
      );
      expect(Get.currentRoute, AppRoutes.paywall);
      final premium = Get.find<PremiumController>();
      expect(
        premium.selectedId.value,
        premium.paywallPlans.any((plan) => plan.productId == 'weekly_pro')
            ? 'weekly_pro'
            : isNotEmpty,
      );
    });

    testWidgets('closing the paywall plans one, buying takes it away',
        (tester) async {
      final planned = android(tester);
      await startApp(
        tester,
        homePrefs,
        remoteConfig: {...noPaywallBeforeHome, ...config(always)},
      );
      expect(count(planned, paywall), 0);
      Get.toNamed(AppRoutes.paywall);
      await tester.pumpAndSettle(const Duration(seconds: 3));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(Get.currentRoute, AppRoutes.home);
      expect(count(planned, paywall), 1);
      expect(
        jsonEncode(planned[paywall.firstId]),
        contains(r'$19.99/year'),
      );
      Get.find<PremiumController>().isPremium.value = true;
      await tester.pumpAndSettle();
      expect(count(planned, paywall), 0);
      expect(count(planned, daily), greaterThan(0));
    });

    testWidgets('premium users get the paywall one with show_for_premium',
        (tester) async {
      final planned = android(tester);
      await startApp(
        tester,
        homePrefs,
        remoteConfig: {
          ...noPaywallBeforeHome,
          ...config({
            ...always,
            'notif_paywall_close': {'show_for_premium': true},
          }),
        },
      );
      final premium = Get.find<PremiumController>();
      Future<void> close() async {
        unawaited(LocalNotificationService.onPaywallClosed(fromOffer: false));
        await tester.pumpAndSettle();
      }

      await close();
      expect(count(planned, paywall), 1);
      // Bought before its time: it still comes.
      premium.isPremium.value = true;
      await tester.pumpAndSettle();
      expect(count(planned, paywall), 1);
      await close();
      expect(count(planned, paywall), 1);
      // Nothing to buy: the tap stays on home.
      await tap(
        tester,
        jsonEncode(one(paywall, productId: 'yearly_pro').toJson()),
      );
      expect(Get.currentRoute, AppRoutes.home);

      // Switched off again.
      RemoteConfigService.testValues.addAll(config(always));
      await close();
      expect(count(planned, paywall), 0);
    });

    testWidgets('closing the offer is about the plan of the offer',
        (tester) async {
      final planned = android(tester);
      await startApp(
        tester,
        homePrefs,
        remoteConfig: {
          'organic_paywall_flow_v1_0_1': '{"reopen_flow": {"enabled": false}, '
              '"inapp_flow": {"open_special_offer_on_close": true}}',
          ...config(always),
        },
      );
      Get.toNamed(AppRoutes.paywall);
      await tester.pumpAndSettle(const Duration(seconds: 3));
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(seconds: 4));
      expect(find.byType(PremiumOfferDialog), findsOneWidget);
      expect(count(planned, paywall), 0);
      Get.back();
      await tester.pumpAndSettle();
      final sent = planned[paywall.firstId]!;
      expect(jsonEncode(sent), contains(r'$11.99/year'));

      // The tap shows the same offer again.
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(
          MethodCall('didReceiveNotificationResponse', {
            'notificationId': 1,
            'notificationResponseType': 0,
            'payload': sent['payload'],
          }),
        ),
        (_) {},
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(PremiumOfferDialog), findsOneWidget);
      expect(Get.currentRoute, isNot(AppRoutes.paywall));
      Get.back();
      await tester.pumpAndSettle();
    });

    testWidgets('Remote Config comes late: planned again, with the paywall '
        'that was closed before', (tester) async {
      final planned = android(tester);
      final answer = Completer<void>();
      RemoteConfigService.testFetch = () => answer.future;
      await startApp(tester, homePrefs, settle: false);
      for (var i = 0; i < 60 && Get.currentRoute != AppRoutes.home; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pumpAndSettle();
      expect(Get.currentRoute, AppRoutes.home);
      // The values of the app.
      expect(count(planned, inactive), greaterThan(0));
      unawaited(LocalNotificationService.onPaywallClosed(fromOffer: false));
      await tester.pumpAndSettle();
      expect(count(planned, paywall), 0);

      RemoteConfigService.testValues.addAll(
        config({...always, 'notif_inactive_user': off}),
      );
      answer.complete();
      await tester.pumpAndSettle();
      expect(count(planned, inactive), 0);
      expect(count(planned, paywall), 1);
      expect(jsonEncode(planned[paywall.firstId]), contains(r'$19.99/year'));
    });

    testWidgets('Remote Config did not come: asked again on return, once',
        (tester) async {
      final planned = android(tester);
      var asked = 0;
      RemoteConfigService.testFetch = () async {
        if (++asked == 1) throw Exception('no answer');
        RemoteConfigService.testValues
            .addAll(config({'notif_inactive_user': off}));
      };
      await startApp(tester, homePrefs);
      expect(asked, 1);
      expect(count(planned, inactive), greaterThan(0));
      for (var i = 0; i < 2; i++) {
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
      }
      expect(asked, 2);
      expect(count(planned, inactive), 0);
    });

    testWidgets('no notification without a price', (tester) async {
      final planned = android(tester);
      await startApp(
        tester,
        homePrefs,
        remoteConfig: {...noPaywallBeforeHome, ...config(always)},
        plans: const [],
      );
      unawaited(LocalNotificationService.onPaywallClosed(fromOffer: false));
      await tester.pumpAndSettle();
      expect(count(planned, paywall), 0);
    });

    testWidgets('started by a tap on the paywall one: no paywall before home',
        (tester) async {
      android(tester, launch: one(paywall, productId: 'yearly_pro'));
      await startApp(tester, homePrefs, remoteConfig: config());
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(Get.currentRoute, AppRoutes.paywall);
      expect(Get.isRegistered<HomeController>(), isTrue);
      expect(Get.find<PremiumController>().selectedId.value, 'yearly_pro');
    });

    testWidgets('started by a tap on the daily one', (tester) async {
      android(tester, launch: one(daily));
      await startApp(
        tester,
        homePrefs,
        remoteConfig: {...noPaywallBeforeHome, ...config()},
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(Get.currentRoute, AppRoutes.addEditRecord);
    });
  });
}
