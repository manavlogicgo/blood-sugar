import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shimmer/shimmer.dart';

import '../../theme/app_colors.dart';
import '../log_event_manager.dart';
import 'ad_format.dart';
import 'ad_helper.dart';
import 'ad_services.dart';
import 'ad_visibility_mixin.dart';

/// Shared behavior of banner and native ads: tries the unit IDs in order, logs
/// every ad event, and refreshes. Ads are requested only while the slot is on
/// screen, because requests without an impression lower the show rate.
abstract class InlineAdWidget extends StatefulWidget {
  const InlineAdWidget({
    super.key,
    required this.adLabel,
    this.padding = EdgeInsets.zero,
  });

  final String adLabel;

  /// Space around the ad. Gone together with the ad when there is none.
  final EdgeInsets padding;
}

/// What the ad reports back, for the listener of each format.
class InlineAdEvents {
  const InlineAdEvents({
    required this.onLoaded,
    required this.onFailed,
    required this.onImpression,
    required this.onClicked,
    required this.onPaid,
  });

  final AdEventCallback onLoaded;
  final AdLoadErrorCallback onFailed;
  final AdEventCallback onImpression;
  final AdEventCallback onClicked;
  final OnPaidEventCallback onPaid;
}

abstract class InlineAdState<W extends InlineAdWidget> extends State<W>
    with WidgetsBindingObserver, AdVisibilityMixin<W> {
  AdWithView? _ad;
  AdWithView? _request;
  Timer? _refreshTimer;
  bool _busy = false;
  bool _failed = false;
  bool _refreshOnReturn = false;

  AdFormat get format;

  /// Size of the slot while the ad loads.
  double get placeholderHeight;
  double get radius;

  /// Creates the ad without loading it.
  Future<AdWithView> create(String unitId, InlineAdEvents events);

  Widget wrapAd(AdWithView ad, Widget child);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) runWhenAdVisible(_load);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    _request?.dispose();
    _ad?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _refreshOnReturn) {
      _refreshOnReturn = false;
      runWhenAdVisible(_load);
    }
  }

  Future<void> _load() async {
    if (_busy) return;
    _busy = true;
    _refreshTimer?.cancel();
    AdWithView? loaded;
    for (final unitId in ADHelper.adUnitIds(widget.adLabel)) {
      loaded = await _loadOne(unitId);
      if (loaded != null || !mounted || !ADService.canShowAds) break;
    }
    _busy = false;
    if (!mounted) {
      loaded?.dispose();
      return;
    }
    if (loaded != null) {
      final old = _ad;
      setState(() => _ad = loaded);
      // The old ad view leaves the screen in the next frame.
      WidgetsBinding.instance.addPostFrameCallback((_) => old?.dispose());
    } else if (_ad == null) {
      setState(() => _failed = true);
      return;
    }
    final interval = ADHelper.refreshInterval(widget.adLabel);
    if (interval != null) {
      _refreshTimer = Timer(interval, () => runWhenAdVisible(_load));
    }
  }

  Future<AdWithView?> _loadOne(String unitId) async {
    final label = widget.adLabel;
    final result = Completer<bool>();
    final ad = await create(
      unitId,
      InlineAdEvents(
        onLoaded: (ad) {
          if (result.isCompleted) return;
          LogEventManager.trackAdMatchedRequest(label, format, ad);
          LogEventManager.logAdLoad(label, format);
          result.complete(true);
        },
        onFailed: (_, error) {
          if (result.isCompleted) return;
          LogEventManager.logAdFailed(label, format, error);
          result.complete(false);
        },
        onImpression: (_) => LogEventManager.logAdShow(label, format),
        onClicked: (ad) {
          LogEventManager.logAdClick(label, format, ad);
          // Coming back from the ad is not a new visit to the app.
          ADService.suppressBackgroundOpenAdFor();
          _refreshOnReturn = ADHelper.refreshAfterClick(label);
        },
        onPaid: (ad, micros, precision, currency) =>
            LogEventManager.logPaidAdEvent(
          label,
          format,
          ad,
          revenue: micros / 1000000,
          precision: precision,
          currency: currency,
        ),
      ),
    );
    if (!mounted) return null;

    _request = ad;
    LogEventManager.trackAdRequest(label, format, unitId);
    var loaded = false;
    try {
      await ad.load();
      loaded = await result.future.timeout(const Duration(seconds: 30));
    } catch (e) {
      debugPrint('[AD] $label did not load: $e');
      if (!result.isCompleted) result.complete(false);
    }
    // dispose() already freed the request of a closed screen.
    if (!mounted) return null;
    _request = null;
    if (loaded) return ad;
    ad.dispose();
    return null;
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return const SizedBox.shrink();
    final ad = _ad;
    return Padding(
      padding: widget.padding,
      child: ad == null
          ? _AdPlaceholder(height: placeholderHeight, radius: radius)
          : wrapAd(ad, AdWidget(key: ObjectKey(ad), ad: ad)),
    );
  }
}

/// Shimmer in the shape of an ad.
class _AdPlaceholder extends StatelessWidget {
  const _AdPlaceholder({required this.height, required this.radius});

  final double height;
  final double radius;

  Widget _box({double? width, double? height}) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: AppColors.whiteColor,
          borderRadius: BorderRadius.circular(6),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final tall = height >= 180;
    final icon = tall ? 40.0 : height - 22;
    return Container(
      height: height,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColors.dividerColor),
      ),
      child: Shimmer.fromColors(
        baseColor: AppColors.cardSurfaceElevated,
        highlightColor: AppColors.dividerColor,
        child: Column(
          children: [
            if (tall) ...[
              Expanded(child: _box(width: double.infinity)),
              const SizedBox(height: 8),
            ],
            SizedBox(
              height: icon,
              child: Row(
                children: [
                  _box(width: icon, height: icon),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _box(width: 130, height: 10),
                        _box(height: 8),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (tall) ...[
              const SizedBox(height: 8),
              _box(width: double.infinity, height: 40),
            ],
          ],
        ),
      ),
    );
  }
}
