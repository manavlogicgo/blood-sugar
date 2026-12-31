import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import '../routes/app_routes.dart';
import '../utils/app_idle.dart';
import '../utils/pref_service.dart';
import 'ad_service/ad_services.dart';
import 'log_event_manager.dart';

/// Asks for the notification permission once per install, on the home screen.
/// Android has the question since version 13; before, it is always allowed.
class NotificationPermissionService {
  NotificationPermissionService._();

  static const _delay = Duration(milliseconds: 800);

  static Timer? _timer;

  static Future<void> onHomeOpened() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    if (PrefService.getBool(PrefService.isNotificationAsked)) return;
    try {
      if (await Permission.notification.isGranted) return;
    } catch (e) {
      debugPrint('[Notification] $e');
      return;
    }
    // Waits until no ad or sheet is in the way.
    _timer?.cancel();
    _timer = Timer.periodic(_delay, (timer) {
      if (!isAppIdleOn(const {AppRoutes.home})) return;
      timer.cancel();
      unawaited(_ask());
    });
  }

  static Future<void> _ask() async {
    await PrefService.setValue(PrefService.isNotificationAsked, true);
    // Some phones pause the app behind the question.
    ADService.suppressBackgroundOpenAdFor(const Duration(minutes: 10));
    try {
      final status = await Permission.notification.request();
      LogEventManager.logEvent('home_notification_permission', {
        'result': status.isGranted
            ? 'allowed'
            : status.isPermanentlyDenied
                ? 'permanently_denied'
                : 'denied',
      });
    } catch (e) {
      debugPrint('[Notification] $e');
    }
    ADService.suppressBackgroundOpenAdFor(const Duration(seconds: 2));
  }

  @visibleForTesting
  static void resetForTest() => _timer?.cancel();
}
