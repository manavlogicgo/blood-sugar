import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_performance/firebase_performance.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';

/// Single entry point for Firebase (Crashlytics, Performance, Analytics).
///
/// Every call is a no-op until [init] succeeds, so the app keeps working
/// offline, in tests, and if Firebase fails to start.
class FirebaseService {
  FirebaseService._();

  static bool _ready = false;
  static bool get isReady => _ready;

  /// Personal health data. These never leave the device.
  static const _privateParams = {'id', 'value', 'status', 'condition'};

  static Future<void> init() async {
    if (_ready) return;
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _ready = true;
    } catch (e) {
      debugPrint('[Firebase] init failed: $e');
      return;
    }

    // Errors thrown inside the Flutter framework (build, layout, gestures).
    FlutterError.onError =
        FirebaseCrashlytics.instance.recordFlutterFatalError;
    // Uncaught async errors outside the framework.
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
  }

  static void logEvent(String name, [Map<String, dynamic>? params]) {
    if (!_ready) return;
    _guard(
      FirebaseAnalytics.instance.logEvent(
        name: name,
        parameters: analyticsParams(params),
      ),
    );
  }

  /// For money only (ads, purchases): the one place where `value` is sent.
  static void logRevenue(
    String name, {
    required double value,
    required String currency,
    Map<String, dynamic>? params,
  }) {
    if (!_ready) return;
    _guard(
      FirebaseAnalytics.instance.logEvent(
        name: name,
        parameters: {
          ...?analyticsParams(params),
          'value': value,
          'currency': currency,
        },
      ),
    );
  }

  /// GA4 needs `items` to report which product was bought.
  static void logPurchase({
    required String productId,
    required double amount,
    required String currency,
    String? transactionId,
    Map<String, dynamic>? params,
  }) {
    if (!_ready) return;
    _guard(
      FirebaseAnalytics.instance.logPurchase(
        value: amount,
        currency: currency,
        transactionId: transactionId,
        items: [
          AnalyticsEventItem(
            itemId: productId,
            itemName: productId,
            price: amount,
            quantity: 1,
          ),
        ],
        parameters: analyticsParams(params),
      ),
    );
  }

  static void setUserProperty(String name, String value) {
    if (!_ready) return;
    _guard(
      FirebaseAnalytics.instance.setUserProperty(name: name, value: value),
    );
  }

  static void logScreen(String screenName) {
    if (!_ready) return;
    _guard(FirebaseAnalytics.instance.logScreenView(screenName: screenName));
    // Shows the last visited screens next to a crash report.
    _guard(FirebaseCrashlytics.instance.log('screen: $screenName'));
  }

  /// Runs [action] and reports how long it took to Performance Monitoring.
  static Future<T> trace<T>(String name, Future<T> Function() action) async {
    if (!_ready) return action();
    final trace = FirebasePerformance.instance.newTrace(name);
    _guard(trace.start());
    try {
      return await action();
    } finally {
      _guard(trace.stop());
    }
  }

  /// Drops [_privateParams] and nulls; Analytics only accepts numbers and
  /// strings of up to 100 characters, so true and false become 1 and 0.
  @visibleForTesting
  static Map<String, Object>? analyticsParams(Map<String, dynamic>? params) {
    if (params == null) return null;
    final result = <String, Object>{
      for (final MapEntry(:key, :value) in params.entries)
        if (value != null && !_privateParams.contains(key))
          key: switch (value) {
            final num number => number,
            final bool flag => flag ? 1 : 0,
            _ => _short(value.toString()),
          },
    };
    return result.isEmpty ? null : result;
  }

  static String _short(String text) =>
      text.length > 100 ? text.substring(0, 100) : text;

  /// A failed report must never surface as an app error.
  static void _guard(Future<void> report) {
    report.catchError((Object e) => debugPrint('[Firebase] $e'));
  }
}
