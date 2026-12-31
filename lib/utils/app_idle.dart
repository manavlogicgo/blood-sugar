import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/ad_service/ad_services.dart';
import '../services/connectivity_service.dart';

/// Whether one of [screens] is open and nothing is on top of it: no ad, dialog,
/// sheet or other screen. For questions the app asks by itself.
bool isAppIdleOn(Set<String> screens) {
  final lifecycle = WidgetsBinding.instance.lifecycleState;
  if (lifecycle != null && lifecycle != AppLifecycleState.resumed) return false;
  if (ADService.isFullScreenAdShowing) return false;
  if (!ConnectivityService.isOnline.value) return false;
  Route<dynamic>? top;
  // Only looks at the top route, closes nothing.
  Get.key.currentState?.popUntil((route) {
    top = route;
    return true;
  });
  return top is PageRoute && screens.contains(top?.settings.name);
}
