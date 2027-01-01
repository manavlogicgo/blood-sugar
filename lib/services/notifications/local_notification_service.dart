import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../controllers/home/home_controller.dart';
import '../../controllers/premium/premium_controller.dart';
import '../../controllers/tracker/tracker_controller.dart';
import '../../data/models/paywall_flow_model.dart';
import '../../routes/app_routes.dart';
import '../../ui/premium/premium_offer_dialog.dart';
import '../../utils/unsaved_input.dart';
import '../log_event_manager.dart';
import '../remote_config_service.dart';
import 'notification_planner.dart';
import 'notification_state.dart';

/// Notifications the phone shows by itself at a set time, also while the app
/// is closed. Remote Config: `notif_settings`, `notif_daily_record`,
/// `notif_export_report`, `notif_paywall_close`, `notif_inactive_user`.
///
/// All of them are planned again whenever something changes: app open, new
/// reading, export, purchase, closed paywall, answer of Remote Config. So a
/// change there reaches a user at the next app open. Until the first answer the
/// values of `defaultNotificationConfig` are used.
class LocalNotificationService {
  LocalNotificationService._();

  static final _plugin = AndroidFlutterLocalNotificationsPlugin();

  static const _details = AndroidNotificationDetails(
    'reminders',
    'Reminders',
    importance: Importance.high,
    priority: Priority.high,
    icon: 'ic_notification',
    color: Color(0xFF0663EC),
    styleInformation: BigTextStyleInformation(''),
  );

  /// A tap does not take the user away from the paywall, or from something
  /// that is being written.
  static bool get _staysHere =>
      Get.currentRoute == AppRoutes.paywall || UnsavedInput.isAnyOpen;

  static Future<void>? _starting;
  static bool _ready = false;
  static NotificationState _state = NotificationState();
  static Future<void>? _queue;
  static bool _planQueued = false;

  /// What Android has now, to not give it the same again.
  static String? _given;

  /// Tapped before home was open.
  static PlannedNotification? _tapped;
  static final _workers = <Worker>[];
  static AppLifecycleListener? _lifecycle;

  static PremiumController get _premium => Get.find<PremiumController>();
  static TrackerController get _tracker => Get.find<TrackerController>();
  static bool get _isHomeOpen => Get.isRegistered<HomeController>();

  /// Asks for no permission: `NotificationPermissionService` does.
  static Future<void> init() => _starting ??= _start();

  static Future<void> _start() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    _state = NotificationState.load();
    try {
      await _plugin.initialize(
        settings: const AndroidInitializationSettings('ic_notification'),
        onDidReceiveNotificationResponse: (response) =>
            _onTap(response.payload, coldStart: false),
      );
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        _onTap(launch?.notificationResponse?.payload, coldStart: true);
      }
    } catch (e) {
      debugPrint('[LocalNotif] init: $e');
      return;
    }
    _ready = true;
    _workers.addAll([
      ever(_premium.isPremium, (bool premium) {
        if (premium && !_isPaywallForUser) _state.paywall = null;
        _planAgain();
      }),
      ever(_tracker.records, (_) => _planAgain()),
    ]);
    RemoteConfigService.updates.addListener(_onRemoteConfig);
    _lifecycle = AppLifecycleListener(
      onResume: () {
        unawaited(RemoteConfigService.refreshIfMissed());
        if (_isHomeOpen) _onOpened();
      },
    );
  }

  /// Whether a tap on the paywall notification started the app. Then no other
  /// paywall comes before home.
  static Future<bool> openedFromPaywall() async {
    await init().timeout(const Duration(seconds: 3), onTimeout: () {});
    return _tapped?.type == NotificationType.paywallClose;
  }

  static Future<void> onHomeOpened() async {
    await init();
    _onOpened();
    final tapped = _tapped;
    _tapped = null;
    if (tapped == null) return;
    // After the first frame of home.
    await Future<void>.delayed(const Duration(milliseconds: 500));
    await _open(tapped);
  }

  /// Also when it comes after home was opened, on slow internet.
  static void _onRemoteConfig() {
    if (_isHomeOpen) _planAgain();
  }

  static void _onOpened() {
    _state.lastOpen = DateTime.now();
    _planAgain();
  }

  static Future<void> onExportUsed() async {
    await init();
    _state.exportUsed = true;
    _planAgain();
  }

  /// Premium users get the paywall one only with `show_for_premium`.
  static bool get _isPaywallForUser =>
      !_premium.isPremium.value ||
      RemoteConfigService.notifPaywallClose.showForPremium;

  /// The paywall, or the offer after it, was closed.
  static Future<void> onPaywallClosed({required bool fromOffer}) async {
    await init();
    if (!_ready) return;
    final closed = (at: DateTime.now(), fromOffer: fromOffer);
    await _run(() async {
      await _takeShown();
      if (!RemoteConfigService.hasNotifPaywallClose) {
        // Remembered until the plan to write about is known.
        _state.closedEarly = closed;
        return _state.save();
      }
      await _addPaywall(closed);
    });
  }

  /// The one of [NotificationState.closedEarly], once Remote Config is there.
  static Future<void> _addEarlyPaywall() async {
    final closed = _state.closedEarly;
    if (closed == null || !RemoteConfigService.hasNotifPaywallClose) return;
    _state.closedEarly = null;
    if (DateTime.now().difference(closed.at) > const Duration(days: 1)) return;
    await _addPaywall(closed);
  }

  static Future<void> _addPaywall(
    ({DateTime at, bool fromOffer}) closed,
  ) async {
    if (!_isPaywallForUser) return _plan();
    final config = RemoteConfigService.notifPaywallClose;
    if (++_state.paywallCloses < config.closeCount) return _state.save();
    _state.paywallCloses = 0;
    var at = closed.at.add(config.delay);
    // Remote Config came later than that.
    if (!at.isAfter(DateTime.now())) {
      at = DateTime.now().add(const Duration(minutes: 2));
    }
    final planner = _planner();
    final offerId = RemoteConfigService.offer.plan.productId;
    final id = closed.fromOffer ? config.offerPlanId ?? offerId : config.planId;
    if (id == null || !planner.canSendPaywall(config, at)) {
      return _state.save();
    }
    // Google Play must not hold up the other notifications.
    final plan = await _premium
        .findPlan(id)
        .timeout(const Duration(seconds: 10), onTimeout: () => null);
    final message =
        plan == null ? null : planner.paywallMessage(config, plan, at);
    if (message == null) {
      debugPrint('[LocalNotif] no price or text for $id');
      return _state.save();
    }
    // Bought in the meantime.
    if (!_isPaywallForUser) return _plan();
    // Replaces one that still waits: the last closed one counts.
    _state.paywall = PlannedNotification(
      type: NotificationType.paywallClose,
      at: at,
      title: message.title,
      body: message.body,
      productId: plan!.productId,
      fromOffer: closed.fromOffer && plan.productId == offerId,
    );
    await _plan();
  }

  // ── Planning ──────────────────────────────────────────────────────────────

  /// One after the other, so that no two change the state at the same time.
  static Future<void> _run(Future<void> Function() job) =>
      _queue = (_queue ?? Future.value()).then((_) => job()).catchError((Object e) {
        debugPrint('[LocalNotif] $e');
      });

  static void _planAgain() {
    if (!_ready || _planQueued) return;
    _planQueued = true;
    unawaited(
      _run(() async {
        _planQueued = false;
        await _takeShown();
        await _addEarlyPaywall();
        await _plan();
      }),
    );
  }

  static Future<void> _takeShown() async {
    var allowed = true;
    try {
      allowed = await Permission.notification.isGranted;
    } catch (_) {}
    for (final type in _state.takeShown(DateTime.now(), allowed: allowed)) {
      LogEventManager.logEvent('local_notif_delivered', {
        'notif_type': type.key,
      });
    }
  }

  static NotificationPlanner _planner() {
    final now = DateTime.now();
    final records = _tracker.records;
    return NotificationPlanner(
      now: now,
      state: _state,
      isPremium: _premium.isPremium.value,
      recordCount: records.length,
      hasRecordToday: records.any(
        (record) => DateUtils.isSameDay(record.dateTime, now),
      ),
    );
  }

  static Future<void> _plan() async {
    final planned = _planner().plan();
    final wanted = jsonEncode([for (final one in planned) one.toJson()]);
    if (wanted != _given) {
      _given = null;
      // Those already shown stay in the notification bar.
      await _plugin.cancelAllPendingNotifications();
      _state.scheduled = [];
      final count = <NotificationType, int>{};
      for (final one in planned) {
        final number = count[one.type] = (count[one.type] ?? 0) + 1;
        await _plugin.zonedSchedule(
          id: one.type.firstId + number - 1,
          title: one.title,
          body: one.body,
          // The exact moment; the time zone does not matter then.
          scheduledDate: tz.TZDateTime.from(one.at, tz.UTC),
          payload: jsonEncode(one.toJson()),
          notificationDetails: _details,
          // A few minutes late is fine, and needs no extra permission.
          scheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
        _state.scheduled.add((one.type, one.at));
        if (kDebugMode) {
          debugPrint('[LocalNotif] ${one.at} ${one.type.key}: ${one.title}');
        }
      }
      _given = wanted;
    }
    await _state.save();
  }

  // ── Tap ───────────────────────────────────────────────────────────────────

  static void _onTap(String? payload, {required bool coldStart}) {
    PlannedNotification? tapped;
    try {
      tapped = PlannedNotification.parse(jsonDecode(payload ?? ''));
    } catch (_) {}
    if (tapped == null) return;
    LogEventManager.logEvent('local_notif_tap', {
      'notif_type': tapped.type.key,
      'app_state': coldStart ? 'closed' : 'running',
      'plan_id': ?tapped.productId,
    });
    if (_isHomeOpen) {
      unawaited(_open(tapped));
    } else {
      _tapped = tapped;
    }
  }

  static Future<void> _open(PlannedNotification tapped) async {
    if (!_isHomeOpen || _staysHere) return;
    Get.until((route) => route.settings.name == AppRoutes.home || route.isFirst);
    final home = Get.find<HomeController>();
    switch (tapped.type) {
      case NotificationType.dailyRecord:
        home.changeTab(0);
        Get.toNamed(AppRoutes.addEditRecord);
      case NotificationType.exportReport:
        // Export is in the settings.
        home.changeTab(2);
      case NotificationType.inactiveUser:
        home.changeTab(0);
      case NotificationType.paywallClose:
        await _openPaywall(tapped);
    }
  }

  /// Leads to the plan and the price that the notification was about. Premium
  /// users have nothing to buy and stay on home.
  static Future<void> _openPaywall(PlannedNotification tapped) async {
    if (_premium.isPremium.value) return;
    if (tapped.fromOffer) {
      if (_premium.offerPlan == null) await _premium.loadPlans();
      if (Get.currentRoute != AppRoutes.home) return;
      if (_premium.shouldShowOffer &&
          RemoteConfigService.offer.plan.productId == tapped.productId) {
        _premium.paywallSource = PaywallEntry.inapp;
        await showPremiumOfferDialog(
          RemoteConfigService.paywallFlow[PaywallEntry.inapp],
        );
        return onPaywallClosed(fromOffer: true);
      }
    }
    if (_premium.isPremium.value) return;
    Get.toNamed(AppRoutes.paywall, arguments: {'product_id': tapped.productId});
  }

  @visibleForTesting
  static void resetForTest() {
    for (final worker in _workers) {
      worker.dispose();
    }
    _workers.clear();
    RemoteConfigService.updates.removeListener(_onRemoteConfig);
    _lifecycle?.dispose();
    _lifecycle = null;
    _starting = null;
    _ready = false;
    _state = NotificationState();
    _queue = null;
    _planQueued = false;
    _given = null;
    _tapped = null;
  }
}
