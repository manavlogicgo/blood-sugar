import 'package:facebook_app_events/facebook_app_events.dart';
import 'package:flutter/foundation.dart';

/// Tells Meta Ads about installs, app opens and purchases, nothing else.
///
/// This is a health app: never send screens, readings, conditions or notes.
/// Automatic event and screen-title logging is off in AndroidManifest.xml.
///
/// Off until `facebook_app_id` and `facebook_client_token` are filled in
/// android/app/src/main/res/values/strings.xml.
class MetaService {
  MetaService._();

  static final _sdk = FacebookAppEvents();
  static bool _ready = false;

  static Future<void> init() async {
    if (_ready || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _sdk.initializeSdk();
      // Reports the install (first time) and the app open.
      await _sdk.activateApp();
      _ready = true;
    } catch (e) {
      debugPrint('[Meta] off: $e');
    }
  }

  static Future<void> logPurchase({
    required String planId,
    required double amount,
    required String currency,
  }) async {
    if (!_ready || amount <= 0) return;
    try {
      await _sdk.logPurchase(
        amount: amount,
        currency: currency,
        parameters: {'plan_id': planId},
      );
    } catch (e) {
      debugPrint('[Meta] purchase not sent: $e');
    }
  }
}
