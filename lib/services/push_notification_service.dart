import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'firebase_service.dart';
import 'log_event_manager.dart';

/// Notifications sent from the Firebase Console. In the background Android
/// shows them without the app. `NotificationPermissionService` asks whether
/// they may be shown.
class PushNotificationService {
  PushNotificationService._();

  @visibleForTesting
  static const channel = MethodChannel('blood_sugar_tracker/notifications');

  static Future<void> init() async {
    // Set up for Android only.
    if (!FirebaseService.isReady ||
        defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    try {
      FirebaseMessaging.onMessage.listen(showWhileOpen);
      FirebaseMessaging.onMessageOpenedApp.listen((_) => _logOpen());
      await listenForOwnTaps();
      final messaging = FirebaseMessaging.instance;
      if (await messaging.getInitialMessage() != null) _logOpen();
      if (kDebugMode) {
        // For "Send test message" in the Firebase Console.
        debugPrint('[Push] token: ${await messaging.getToken()}');
      }
    } catch (e) {
      debugPrint('[Push] $e');
    }
  }

  /// Taps on those of [showWhileOpen]: Firebase does not know about them. The
  /// app may have been closed in the meantime.
  @visibleForTesting
  static Future<void> listenForOwnTaps() async {
    channel.setMethodCallHandler((call) async {
      if (call.method == 'onTap') _logOpen();
    });
    try {
      if (await channel.invokeMethod<bool>('takeTap') ?? false) _logOpen();
    } catch (e) {
      debugPrint('[Push] $e');
    }
  }

  /// `notification_open` is a name only Firebase itself may use.
  static void _logOpen() => LogEventManager.logEvent('push_notif_tap');

  @visibleForTesting
  static Future<void> showWhileOpen(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;
    try {
      await channel.invokeMethod<void>('show', {
        'title': notification.title,
        'body': notification.body,
      });
    } catch (e) {
      debugPrint('[Push] $e');
    }
  }
}
