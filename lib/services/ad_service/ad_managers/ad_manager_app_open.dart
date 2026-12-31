import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../../routes/app_routes.dart';
import '../../connectivity_service.dart';
import '../ad_format.dart';
import '../ad_helper.dart';
import '../ad_label_key.dart';
import '../ad_services.dart';
import 'full_screen_ad_manager.dart';

/// App open ads. Also shows one when the user comes back to the app: it is
/// requested when the app goes to the background.
class AdManagerAppOpen extends FullScreenAdManager<AppOpenAd>
    with WidgetsBindingObserver {
  DateTime? _leftAt;
  bool _skipThisReturn = false;
  bool _observing = false;

  @override
  AdFormat get format => AdFormat.appOpen;

  @override
  Duration get maxAge => const Duration(hours: 3, minutes: 50);

  @override
  void request(
    String unitId, {
    required void Function(AppOpenAd ad) onLoaded,
    required void Function(LoadAdError error) onFailed,
  }) =>
      AppOpenAd.load(
        adUnitId: unitId,
        request: const AdRequest(),
        adLoadCallback: AppOpenAdLoadCallback(
          onAdLoaded: onLoaded,
          onAdFailedToLoad: onFailed,
        ),
      );

  @override
  void setCallback(
    AppOpenAd ad,
    FullScreenContentCallback<AppOpenAd> callback,
  ) =>
      ad.fullScreenContentCallback = callback;

  @override
  Future<void> present(AppOpenAd ad) => ad.show();

  void startWatching() {
    if (_observing) return;
    _observing = true;
    WidgetsBinding.instance.addObserver(this);
  }

  static const _label = ADLabelKey.backgroundOpenApp;

  /// Splash has its own ad. The uninstall shortcut brings the app back to an
  /// uninstall screen, which must not be covered.
  static const _noAdRoutes = {
    AppRoutes.splash,
    AppRoutes.paywall,
    AppRoutes.uninstallRetention,
    AppRoutes.uninstallReason,
    AppRoutes.uninstallThankYou,
  };

  bool get _allowed =>
      ADHelper.isAdEnable(_label) &&
      ConnectivityService.isOnline.value &&
      !_noAdRoutes.contains(Get.currentRoute);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && _leftAt == null) {
      // A full-screen ad also pauses the app; that is not leaving it.
      if (ADService.isFullScreenAdShowing) return;
      _leftAt = DateTime.now();
      _skipThisReturn = ADService.isBackgroundOpenAdSuppressed;
      if (_allowed && !_skipThisReturn) {
        unawaited(load(_label, ADHelper.adUnitIds(_label)));
      }
    } else if (state == AppLifecycleState.resumed && _leftAt != null) {
      final away = DateTime.now().difference(_leftAt!);
      _leftAt = null;
      ADService.clearBackgroundOpenAdSuppression();
      if (_skipThisReturn ||
          !_allowed ||
          away < const Duration(milliseconds: 1500) ||
          ADService.isFullScreenAdCooldownActive) {
        return;
      }
      unawaited(show(_label));
    }
  }
}
