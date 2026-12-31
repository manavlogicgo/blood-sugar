import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../routes/app_routes.dart';
import '../services/ad_service/ad_services.dart';
import '../services/rate_us_service.dart';
import 'rate_us_sheet.dart';

/// Opens the rating sheet by itself, as soon as nothing else is in the way.
class RateUsPrompt {
  RateUsPrompt._();

  static const _checkEvery = Duration(milliseconds: 500);
  static const _checks = 120;

  /// Nobody is interrupted while entering a record or reading an article.
  static const _screens = {AppRoutes.home, AppRoutes.history};

  static Timer? _timer;
  static bool _sessionChecked = false;

  /// Asks once per app start when the number of app opens is due.
  static void onHomeOpened() {
    if (_sessionChecked) return;
    _sessionChecked = true;
    if (RateUsService.isSessionDue) _askAfter(RateUsService.config.homeDelay);
  }

  /// Call when the record screen is closed and `RateUsService.countSave` said
  /// that it is time.
  static void onRecordSaved() => _askAfter(RateUsService.config.saveDelay);

  static void _askAfter(Duration delay) {
    _timer?.cancel();
    _timer = Timer(delay, () => _ask(_checks));
  }

  static void _ask(int checksLeft) {
    final context = Get.key.currentContext;
    // The user may have rated from Settings in the meantime.
    if (context == null || !RateUsService.canAsk) return;
    if (_isFree) {
      showRateUsSheet(context);
    } else if (checksLeft > 0) {
      _timer = Timer(_checkEvery, () => _ask(checksLeft - 1));
    }
  }

  /// No ad, dialog, sheet or other screen is on top.
  static bool get _isFree {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) {
      return false;
    }
    if (ADService.isFullScreenAdShowing) return false;
    Route<dynamic>? top;
    // Only looks at the top route, closes nothing.
    Get.key.currentState?.popUntil((route) {
      top = route;
      return true;
    });
    return top is PageRoute && _screens.contains(top?.settings.name);
  }

  @visibleForTesting
  static void resetForTest() {
    _timer?.cancel();
    _sessionChecked = false;
  }
}
