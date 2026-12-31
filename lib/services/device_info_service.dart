import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../utils/pref_service.dart';
import 'firebase_service.dart';
import 'log_event_manager.dart';

/// Sends `device_info` once per install: memory, storage, network and the
/// like, to see on which phones the app runs.
class DeviceInfoService {
  DeviceInfoService._();

  @visibleForTesting
  static const channel = MethodChannel('blood_sugar_tracker/device_info');

  @visibleForTesting
  static bool canSend() => FirebaseService.isReady;

  static Future<void> logOnce({bool Function() ready = canSend}) async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    if (PrefService.getBool(PrefService.isDeviceInfoLogged)) return;
    // Without Firebase the event would be lost; the next start tries again.
    if (!ready()) return;
    try {
      final info =
          await channel.invokeMapMethod<String, dynamic>('getDeviceInfo');
      if (info == null) return;
      LogEventManager.logEvent('device_info', info);
      await PrefService.setValue(PrefService.isDeviceInfoLogged, true);
    } catch (e) {
      debugPrint('[DeviceInfo] $e');
    }
  }
}
