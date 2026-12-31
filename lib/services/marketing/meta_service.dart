import 'dart:async';

import 'package:facebook_app_events/facebook_app_events.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;

import '../ad_service/consent_service.dart';

/// Tells Meta Ads about installs, app opens, ad revenue, trials and purchases,
/// nothing else.
///
/// This is a health app: never send readings, conditions or notes. Automatic
/// logging is off in AndroidManifest.xml: it can send texts of the screen, and
/// would report every purchase a second time.
///
/// The IDs are in android/app/src/main/res/values/strings.xml.
class MetaService {
  MetaService._();

  static final _sdk = FacebookAppEvents();
  static bool _ready = false;
  static bool _started = false;

  /// Events from before the consent answer: sent after a yes, dropped after a
  /// no. Null once the answer is known.
  static List<Future<void> Function()>? _waiting = [];
  static AppLifecycleListener? _lifecycle;
  static DateTime? _leftAt;

  /// `source` of every purchase event.
  static const purchaseSource = 'BloodSugar_InApp_Purchase';

  /// Starts after the consent message has been answered, and follows the answer
  /// when it is changed in Settings.
  static Future<void> start() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    if (!await ConsentService.allowsAdPartners()) {
      _ready = false;
      _waiting = null;
      return;
    }
    if (_ready) return;
    try {
      if (!_started) {
        await _sdk.initializeSdk();
        // Reports the install, once. The SDK leaves out the app open while
        // automatic logging is off, so that is sent here.
        await _sdk.activateApp();
        _started = true;
        _lifecycle = AppLifecycleListener(
          onPause: () => _leftAt = DateTime.now(),
          onResume: _onResume,
        );
        _ready = true;
        _logAppOpen();
      }
      _ready = true;
      final waiting = _waiting ?? const [];
      _waiting = null;
      waiting.forEach(_send);
    } catch (e) {
      debugPrint('[Meta] off: $e');
    }
  }

  /// Meta counts a return within a minute as the same visit.
  static void _onResume() {
    final leftAt = _leftAt;
    _leftAt = null;
    if (leftAt == null) return;
    if (DateTime.now().difference(leftAt) >= const Duration(minutes: 1)) {
      _logAppOpen();
    }
  }

  static void _logAppOpen() =>
      _send(() => _sdk.logEvent(name: 'fb_mobile_activate_app'));

  /// An ad was counted by AdMob and earned [revenue].
  static void logAdImpression({
    required double revenue,
    required String currency,
    required String adFormat,
    required String adLabel,
    required String adUnitId,
    required String network,
    required String adSource,
  }) =>
      _send(
        () => _sdk.logEvent(
          name: FacebookAppEvents.eventNameAdImpression,
          valueToSum: revenue,
          parameters: {
            'fb_ad_type': adFormat,
            FacebookAppEvents.paramNameCurrency: currency,
            'ad_screen_name': adLabel,
            'ad_unit_id': adUnitId,
            'ad_platform': 'Admob',
            'network': network,
            'ad_source': adSource,
            'value': revenue,
          },
        ),
      );

  /// [amount] is what is paid today. Meta takes no purchase of 0, so a free
  /// trial is a `StartTrial` with the [regularPrice].
  static void logPurchase({
    required String planId,
    required double amount,
    required double regularPrice,
    required String currency,
  }) {
    final params = {'plan_id': planId, 'source': purchaseSource};
    _send(
      () => amount > 0
          ? _sdk.logPurchase(
              amount: amount,
              currency: currency,
              parameters: params,
            )
          : _sdk.logStartTrial(
              price: regularPrice,
              currency: currency,
              orderId: planId,
              parameters: params,
            ),
    );
  }

  static void _send(Future<void> Function() event) {
    if (!_ready) {
      if (defaultTargetPlatform == TargetPlatform.android) _waiting?.add(event);
      return;
    }
    unawaited(
      event().catchError((Object e) => debugPrint('[Meta] not sent: $e')),
    );
  }

  @visibleForTesting
  static void resetForTest() {
    _lifecycle?.dispose();
    _lifecycle = null;
    _leftAt = null;
    _ready = _started = false;
    _waiting = [];
  }
}
