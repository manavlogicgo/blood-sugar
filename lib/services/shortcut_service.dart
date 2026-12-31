import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../constant/app_strings.dart';
import '../routes/app_routes.dart';
import 'ad_service/ad_services.dart';
import 'log_event_manager.dart';

/// "Uninstall" in the menu of the app icon (long press on the launcher), and
/// the system page where the app can be removed. Android only, MainActivity.kt.
class ShortcutService {
  ShortcutService._();

  static const _channel = MethodChannel('blood_sugar_tracker/shortcuts');
  static const _uninstall = 'uninstall';

  static bool _tappedDuringSplash = false;

  /// Listens for a tap while the app is already running.
  static void init() {
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'onShortcut' || call.arguments != _uninstall) return;
      switch (Get.currentRoute) {
        case AppRoutes.splash || '':
          _tappedDuringSplash = true;
        case AppRoutes.uninstallRetention ||
              AppRoutes.uninstallReason ||
              AppRoutes.uninstallThankYou:
          break;
        default:
          openUninstall();
      }
    });
  }

  /// Whether the shortcut started the app. True only once.
  static Future<bool> takeUninstall() async {
    final tapped = _tappedDuringSplash ||
        await _invoke<String>('takeShortcut') == _uninstall;
    _tappedDuringSplash = false;
    return tapped;
  }

  /// [replace]: from splash, where there is no screen to go back to.
  static void openUninstall({bool replace = false}) {
    LogEventManager.logEvent('uninstall_shortcut_click');
    const route = AppRoutes.uninstallRetention;
    replace ? Get.offAllNamed(route) : Get.toNamed(route);
  }

  /// Adds or translates the shortcut.
  static Future<void> update() => _invoke<void>(
        'setUninstallShortcut',
        AppStrings.shortcutUninstall.tr,
      );

  /// The system page of this app, with its Uninstall button.
  static Future<bool> openAppInfo() async {
    ADService.suppressBackgroundOpenAdFor(const Duration(minutes: 10));
    return await _invoke<bool>('openAppInfo') ?? false;
  }

  static Future<T?> _invoke<T>(String method, [Object? arguments]) async {
    if (defaultTargetPlatform != TargetPlatform.android) return null;
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } catch (e) {
      debugPrint('[Shortcut] $method: $e');
      return null;
    }
  }
}
