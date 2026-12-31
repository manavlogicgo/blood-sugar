import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../log_event_manager.dart';
import '../ad_format.dart';
import '../ad_helper.dart';
import '../ad_services.dart';

/// Loads, keeps and shows one full-screen ad of type [T].
abstract class FullScreenAdManager<T extends AdWithoutView> {
  AdFormat get format;

  /// Google does not count impressions of older ads.
  Duration get maxAge;

  void request(
    String unitId, {
    required void Function(T ad) onLoaded,
    required void Function(LoadAdError error) onFailed,
  });

  void setCallback(T ad, FullScreenContentCallback<T> callback);

  Future<void> present(T ad);

  T? _ad;
  DateTime? _loadedAt;
  Future<bool>? _loading;

  bool get isReady {
    final loadedAt = _loadedAt;
    if (loadedAt != null && DateTime.now().difference(loadedAt) > maxAge) {
      dispose();
    }
    return _ad != null;
  }

  void dispose() {
    _ad?.dispose();
    _ad = null;
    _loadedAt = null;
  }

  /// Tries [unitIds] in order. True when an ad is ready.
  Future<bool> load(String adLabel, List<String> unitIds) async {
    if (isReady) return true;
    return _loading ??= _loadFirst(adLabel, unitIds)
        .whenComplete(() => _loading = null);
  }

  Future<bool> _loadFirst(String adLabel, List<String> unitIds) async {
    for (final (index, unitId) in unitIds.indexed) {
      if (!ADService.canShowAds) return false;
      if (await _loadOne(adLabel, unitId, index)) return true;
    }
    return false;
  }

  Future<bool> _loadOne(String adLabel, String unitId, int index) {
    final result = Completer<bool>();
    void finish(bool loaded) {
      if (!result.isCompleted) result.complete(loaded);
    }

    LogEventManager.trackAdRequest(adLabel, format, unitId);
    request(
      unitId,
      onLoaded: (ad) {
        // An ad that comes after the timeout is kept for the next time.
        if (_ad != null || !ADService.canShowAds) {
          ad.dispose();
          return finish(false);
        }
        _ad = ad;
        _loadedAt = DateTime.now();
        LogEventManager.trackAdMatchedRequest(adLabel, format, ad);
        LogEventManager.logAdLoad(adLabel, format);
        finish(true);
      },
      onFailed: (error) {
        LogEventManager.logAdFailed(adLabel, format, error);
        finish(false);
      },
    );
    return result.future.timeout(
      ADHelper.loadTimeout(adLabel, format, index),
      onTimeout: () => false,
    );
  }

  /// Completes when the ad is closed: true if it was on screen.
  Future<bool> show(String adLabel, {VoidCallback? onShowed}) async {
    final state = WidgetsBinding.instance.lifecycleState;
    final inForeground = state == null || state == AppLifecycleState.resumed;
    // Premium may have started while the ad was loading.
    if (!ADService.canShowAds ||
        !isReady ||
        !inForeground ||
        ADService.isFullScreenAdShowing) {
      return false;
    }
    final ad = _ad!;
    _ad = null;
    _loadedAt = null;

    final result = Completer<bool>();
    void finish(bool shown) {
      if (result.isCompleted) return;
      ad.dispose();
      result.complete(shown);
    }

    ad.onPaidEvent = (ad, micros, precision, currency) =>
        LogEventManager.logPaidAdEvent(
          adLabel,
          format,
          ad,
          revenue: micros / 1000000,
          precision: precision,
          currency: currency,
        );
    setCallback(
      ad,
      FullScreenContentCallback<T>(
        onAdShowedFullScreenContent: (_) {
          onShowed?.call();
          LogEventManager.logAdShow(adLabel, format);
        },
        onAdClicked: (ad) => LogEventManager.logAdClick(adLabel, format, ad),
        onAdDismissedFullScreenContent: (_) {
          LogEventManager.logAdClose(adLabel, format);
          finish(true);
        },
        onAdFailedToShowFullScreenContent: (_, error) {
          LogEventManager.logAdShowFailed(adLabel, format, error.message);
          finish(false);
        },
      ),
    );

    ADService.setFullScreenAdShowing(true);
    try {
      await present(ad);
      return await result.future;
    } catch (e) {
      LogEventManager.logAdShowFailed(adLabel, format, '$e');
      finish(false);
      return false;
    } finally {
      ADService.setFullScreenAdShowing(false);
    }
  }
}
