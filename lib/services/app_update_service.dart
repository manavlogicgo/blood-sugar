import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:in_app_update/in_app_update.dart';

import '../constant/app_constant.dart';
import '../data/models/update_config_model.dart';
import '../utils/pref_service.dart';
import 'ad_service/ad_services.dart';
import 'log_event_manager.dart';
import 'remote_config_service.dart';

/// The calls to Google Play, replaced in tests.
class UpdateStore {
  const UpdateStore();

  bool get isSupported => GetPlatform.isAndroid;

  Future<AppUpdateInfo> check() => InAppUpdate.checkForUpdate();
  Future<AppUpdateResult> startImmediate() =>
      InAppUpdate.performImmediateUpdate();

  /// Completes when the download is done, not when the user accepts.
  Future<AppUpdateResult> startFlexible() => InAppUpdate.startFlexibleUpdate();
  Stream<InstallStatus> get installStates => InAppUpdate.installUpdateListener;
  Future<void> install() => InAppUpdate.completeFlexibleUpdate();
}

/// Google Play's own update screens. Remote Config `update_config` says who is
/// asked; Play says whether there is a newer version to install.
///
/// Whatever goes wrong here (no internet, not installed from Play, no newer
/// version there yet), the app goes on as usual.
class AppUpdateService {
  AppUpdateService._();

  static const _checkTimeout = Duration(seconds: 6);

  /// Play covers the app at once. Still uncovered after this: it never opened.
  static const _openWithinSeconds = 10;

  @visibleForTesting
  static UpdateStore store = const UpdateStore();

  /// A soft update is downloaded and only needs a restart.
  static final isReadyToInstall = false.obs;

  static bool _softChecked = false;

  static UpdateKind get _kind => RemoteConfigService.update.kindFor(appVersion);

  @visibleForTesting
  static void resetForTest() {
    store = const UpdateStore();
    _softChecked = false;
    isReadyToInstall.value = false;
  }

  static Future<AppUpdateInfo?> _check() async {
    if (!store.isSupported) return null;
    try {
      return await store.check().timeout(_checkTimeout);
    } catch (e) {
      debugPrint('[AppUpdate] check failed: $e');
      return null;
    }
  }

  static bool _isInProgress(AppUpdateInfo info) =>
      info.updateAvailability ==
      UpdateAvailability.developerTriggeredUpdateInProgress;

  static bool _isAvailable(AppUpdateInfo info) =>
      info.updateAvailability == UpdateAvailability.updateAvailable;

  static bool get _isInFront {
    final state = WidgetsBinding.instance.lifecycleState;
    return state == null || state == AppLifecycleState.resumed;
  }

  // ── Force ─────────────────────────────────────────────────────────────────

  /// Completes when the app may be used. While a forced update can be
  /// installed it does not: closing Play's screen opens it again.
  static Future<void> runForceUpdate() async {
    if (_kind != UpdateKind.force) return;
    var triedInstall = false;
    while (true) {
      final info = await _check();
      if (info == null) return;
      if (info.installStatus == InstallStatus.downloaded && !triedInstall) {
        // Downloaded earlier as a soft update.
        triedInstall = true;
        installDownloaded();
        await Future.delayed(const Duration(seconds: _openWithinSeconds));
        continue;
      }
      if (!_isInProgress(info) &&
          !(_isAvailable(info) && info.immediateUpdateAllowed)) {
        return;
      }
      await _onOffered(UpdateKind.force);
      ADService.suppressBackgroundOpenAdFor();
      final result = await _startImmediate();
      _log(UpdateKind.force, switch (result) {
        AppUpdateResult.success => 'accepted',
        AppUpdateResult.userDeniedUpdate => 'refused',
        AppUpdateResult.inAppUpdateFailed => 'failed',
      });
      if (result != AppUpdateResult.success) await _forgetOffer();
      if (result == AppUpdateResult.inAppUpdateFailed) return;
      do {
        await Future.delayed(const Duration(seconds: 1));
      } while (!_isInFront);
    }
  }

  static Future<AppUpdateResult> _startImmediate() async {
    final done = Completer<AppUpdateResult>();
    void finish(AppUpdateResult result) {
      if (!done.isCompleted) done.complete(result);
    }

    unawaited(
      store.startImmediate().then(
        finish,
        onError: (Object e) {
          debugPrint('[AppUpdate] force failed: $e');
          finish(AppUpdateResult.inAppUpdateFailed);
        },
      ),
    );
    // Play gives no answer when its screen could not open.
    var uncovered = 0;
    final watch = Timer.periodic(const Duration(seconds: 1), (_) {
      uncovered = _isInFront ? uncovered + 1 : 0;
      if (uncovered >= _openWithinSeconds) {
        finish(AppUpdateResult.inAppUpdateFailed);
      }
    });
    final result = await done.future;
    watch.cancel();
    return result;
  }

  // ── Soft ──────────────────────────────────────────────────────────────────

  /// Whether home still has to look for a soft update in this app start.
  static bool get shouldCheckSoft =>
      !_softChecked && store.isSupported && _kind == UpdateKind.soft;

  /// Asks once per app start, and never again for a version the user refused.
  /// [canAsk] is read right before Play's dialog, as the check takes a moment.
  static Future<void> runSoftUpdate({required bool Function() canAsk}) async {
    if (!shouldCheckSoft) return;
    _softChecked = true;
    final info = await _check();
    if (info == null) return;
    if (info.installStatus == InstallStatus.downloaded) {
      isReadyToInstall.value = true;
      return;
    }
    final version = info.availableVersionCode ?? 0;
    if (!_isInProgress(info)) {
      if (!_isAvailable(info) || !info.flexibleUpdateAllowed) return;
      if (PrefService.getInt(PrefService.softUpdateRefused) == version) return;
    }
    if (!canAsk()) {
      _softChecked = false;
      return;
    }
    await _onOffered(UpdateKind.soft);
    // Play answers only after the download, so a yes is seen by its start.
    var accepted = false;
    void onAccepted() {
      if (accepted) return;
      accepted = true;
      _log(UpdateKind.soft, 'accepted');
    }

    final states = store.installStates.listen(
      (state) {
        if (state == InstallStatus.pending ||
            state == InstallStatus.downloading ||
            state == InstallStatus.downloaded) {
          onAccepted();
        }
      },
      onError: (_) {},
    );
    ADService.suppressBackgroundOpenAdFor();
    var result = AppUpdateResult.inAppUpdateFailed;
    try {
      result = await store.startFlexible();
    } catch (e) {
      debugPrint('[AppUpdate] soft failed: $e');
    }
    unawaited(states.cancel());
    if (result == AppUpdateResult.success) onAccepted();
    _log(UpdateKind.soft, switch (result) {
      AppUpdateResult.success => 'downloaded',
      AppUpdateResult.userDeniedUpdate => 'refused',
      AppUpdateResult.inAppUpdateFailed => 'failed',
    });
    if (result != AppUpdateResult.success) await _forgetOffer();
    if (result == AppUpdateResult.userDeniedUpdate) {
      await PrefService.setValue(PrefService.softUpdateRefused, version);
    }
    isReadyToInstall.value = result == AppUpdateResult.success;
  }

  /// Closes the app, installs and opens it again.
  static void installDownloaded() {
    ADService.suppressBackgroundOpenAdFor();
    // Never completes when it works.
    unawaited(
      store.install().catchError((Object e) {
        debugPrint('[AppUpdate] install failed: $e');
        isReadyToInstall.value = false;
      }),
    );
  }

  // ── Events ────────────────────────────────────────────────────────────────

  /// `force_update_shown`, `soft_update_refused`, ...
  /// [from] is the version before the update, once that is installed.
  static void _log(UpdateKind kind, String action, {String? from}) {
    final config = RemoteConfigService.update;
    LogEventManager.logEvent('${kind.name}_update_$action', {
      'current_version': appVersion,
      'update_type': kind.name,
      if (from != null)
        'from_version': from
      else if (kind == UpdateKind.force)
        'min_version': config.forceVersion
      else
        'latest_version': config.softVersion,
    });
  }

  /// Installing closes the app before anything can be logged, so the offer is
  /// stored for the new version ([logIfInstalled]).
  static Future<void> _onOffered(UpdateKind kind) async {
    _log(kind, 'shown');
    await PrefService.setValue(
      PrefService.offeredUpdate,
      '${kind.name}|$appVersion',
    );
  }

  static Future<void> _forgetOffer() =>
      PrefService.remove(PrefService.offeredUpdate);

  /// Logs once which kind of update brought this version.
  static void logIfInstalled() {
    final offer = PrefService.getString(PrefService.offeredUpdate).split('|');
    if (offer.length != 2) return;
    final kind = UpdateKind.values.asNameMap()[offer[0]];
    if (kind == null || !UpdateConfig.isOlder(offer[1], appVersion)) return;
    unawaited(_forgetOffer());
    _log(kind, 'installed', from: offer[1]);
  }
}
