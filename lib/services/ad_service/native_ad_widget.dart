import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_format.dart';
import 'ad_helper.dart';
import 'ad_managers/ad_manager_native.dart';
import 'ad_shimmer.dart';
import 'inline_ad_state.dart';

/// Native ad in one of the [NativeAdVariant] designs, chosen in Remote Config.
class NativeAdWidget extends InlineAdWidget {
  const NativeAdWidget({
    super.key,
    required super.adLabel,
    super.padding,
    super.spaceWithout,
  });

  @override
  State<NativeAdWidget> createState() => _NativeAdWidgetState();
}

class _NativeAdWidgetState extends InlineAdState<NativeAdWidget> {
  late final _variant = ADHelper.nativeVariant(widget.adLabel);

  @override
  AdFormat get format => AdFormat.native;

  @override
  Widget get placeholder => NativeAdShimmer(variant: _variant);

  @override
  Future<AdWithView> create(String unitId, InlineAdEvents events) async =>
      AdManagerNative.create(
        unitId,
        _variant.factoryId,
        NativeAdListener(
          onAdLoaded: events.onLoaded,
          onAdFailedToLoad: events.onFailed,
          onAdImpression: events.onImpression,
          onAdClicked: events.onClicked,
          onPaidEvent: events.onPaid,
        ),
      );

  @override
  Widget wrapAd(AdWithView ad, Widget child) =>
      SizedBox(height: _variant.height, child: child);
}
