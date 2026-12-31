import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import 'log_event_manager.dart';

/// The app can only be used with internet: `NoInternetGate` covers everything
/// while [isOnline] is false, and goes away by itself.
///
/// Online means that a server can be found, not only that Wi-Fi is on.
class ConnectivityService with WidgetsBindingObserver {
  ConnectivityService._();

  static final isOnline = true.obs;

  static const _recheckEvery = Duration(seconds: 3);
  static const _timeout = Duration(seconds: 5);

  /// One is enough. More than one, as some countries block some of them.
  static const _hosts = [
    'google.com',
    'cloudflare.com',
    'firebaseremoteconfig.googleapis.com',
  ];

  static final _observer = ConnectivityService._();
  static StreamSubscription<List<ConnectivityResult>>? _changes;
  static Timer? _recheck;
  static Future<bool>? _checking;

  /// Replaces the real check in tests.
  @visibleForTesting
  static Future<bool> Function()? testCheck;

  /// Call before `runApp`: whoever is registered first gets system back first.
  static void start() {
    WidgetsBinding.instance.addObserver(_observer);
    _changes ??= Connectivity().onConnectivityChanged.listen(
      (_) => refresh(),
      onError: (Object e) => debugPrint('[Internet] $e'),
    );
    unawaited(refresh());
  }

  /// Checks now. Calls at the same time share one check.
  static Future<bool> refresh() =>
      _checking ??= _check().whenComplete(() => _checking = null);

  /// Completes as soon as there is internet.
  static Future<void> waitUntilOnline() async {
    if (await refresh()) return;
    await isOnline.stream.firstWhere((online) => online);
  }

  static Future<bool> _check() async {
    var online = await _hasInternet();
    if (!online && isOnline.value) {
      // Changing from Wi-Fi to mobile data takes a moment.
      await Future<void>.delayed(const Duration(seconds: 1));
      online = await _hasInternet();
    }
    // Android may cut off an app in the background; that says nothing.
    if (!online && _inBackground) return isOnline.value;
    _apply(online);
    return online;
  }

  static bool get _inBackground {
    final state = WidgetsBinding.instance.lifecycleState;
    return state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden;
  }

  static void _apply(bool online) {
    if (online) {
      _recheck?.cancel();
      _recheck = null;
      if (!isOnline.value) LogEventManager.logEvent('no_internet_restored');
    } else {
      // Android does not tell when a connected Wi-Fi gets internet again.
      _recheck ??= Timer.periodic(_recheckEvery, (_) {
        if (!_inBackground) refresh();
      });
      if (isOnline.value) LogEventManager.logScreenView('no_internet');
    }
    isOnline.value = online;
  }

  static Future<bool> _hasInternet() async {
    if (testCheck case final check?) return check();
    try {
      final networks = await Connectivity().checkConnectivity();
      if (networks.every((n) => n == ConnectivityResult.none)) return false;
    } catch (e) {
      debugPrint('[Internet] $e');
    }
    final found = Completer<bool>();
    var open = _hosts.length;
    for (final host in _hosts) {
      unawaited(
        InternetAddress.lookup(host).timeout(_timeout).then(
          (addresses) => addresses.isNotEmpty,
          onError: (_) => false,
        ).then((ok) {
          open--;
          if (!found.isCompleted && (ok || open == 0)) found.complete(ok);
        }),
      );
    }
    return found.future;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  /// No way around the screen with system back.
  @override
  Future<bool> didPopRoute() async {
    if (isOnline.value) return false;
    LogEventManager.logBackClick('no_internet', source: BackSource.system);
    return true;
  }

  @visibleForTesting
  static void startForTest() =>
      WidgetsBinding.instance.addObserver(_observer);

  @visibleForTesting
  static void resetForTest() {
    WidgetsBinding.instance.removeObserver(_observer);
    _recheck?.cancel();
    _recheck = null;
    _checking = null;
    testCheck = null;
    isOnline.value = true;
  }
}
