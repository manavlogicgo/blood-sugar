import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_format.dart';
import 'ad_helper.dart';
import 'ad_shimmer.dart';
import 'inline_ad_state.dart';

/// Banner ad. Remote Config `layout`: adaptive (default), standard, large,
/// medium_rectangle or collapsible.
class BannerAdWidget extends InlineAdWidget {
  const BannerAdWidget({
    super.key,
    required super.adLabel,
    super.padding,
    super.spaceWithout,
  });

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends InlineAdState<BannerAdWidget> {
  late final _type = ADHelper.bannerType(widget.adLabel);

  AdSize? get _fixedSize => switch (_type) {
        'standard' => AdSize.banner,
        'large' => AdSize.largeBanner,
        'medium_rectangle' || 'mrec' => AdSize.mediumRectangle,
        _ => null,
      };

  @override
  AdFormat get format => AdFormat.banner;

  @override
  Widget get placeholder =>
      BannerAdShimmer(height: _fixedSize?.height.toDouble() ?? 60);

  Future<AdSize> _size() async {
    final fixed = _fixedSize;
    if (fixed != null) return fixed;
    final width = MediaQuery.sizeOf(context).width.truncate();
    // The newer "large" size is much taller than a normal bottom banner.
    // ignore: deprecated_member_use
    return await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(
          width,
        ) ??
        AdSize.banner;
  }

  @override
  Future<AdWithView> create(String unitId, InlineAdEvents events) async =>
      BannerAd(
        adUnitId: unitId,
        size: await _size(),
        request: AdRequest(
          extras: _type == 'collapsible'
              ? const {'collapsible': 'bottom'}
              : null,
        ),
        listener: BannerAdListener(
          onAdLoaded: events.onLoaded,
          onAdFailedToLoad: events.onFailed,
          onAdImpression: events.onImpression,
          onAdClicked: events.onClicked,
          onPaidEvent: events.onPaid,
        ),
      );

  @override
  Widget wrapAd(AdWithView ad, Widget child) {
    final size = (ad as BannerAd).size;
    return Center(
      heightFactor: 1,
      child: SizedBox(
        width: size.width.toDouble(),
        height: size.height.toDouble(),
        child: child,
      ),
    );
  }
}
