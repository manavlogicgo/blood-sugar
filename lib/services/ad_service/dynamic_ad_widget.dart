import 'package:flutter/material.dart';
import 'ad_helper.dart';
import 'banner_ad_widget.dart';
import 'native_ad_widget.dart';

/// Placement-driven ad widget. Swaps between banner and native automatically
/// based on config (renders nothing cleanly when `showAds` is false).
class DynamicAdWidget extends StatelessWidget {
  const DynamicAdWidget({
    super.key,
    required this.placement,
    this.isNative = false,
  });

  final String placement;
  final bool isNative;

  @override
  Widget build(BuildContext context) {
    if (!ADHelper.isPlacementEnabled(placement)) {
      return const SizedBox.shrink();
    }
    return isNative
        ? NativeAdWidget(placement: placement)
        : BannerAdWidget(placement: placement);
  }
}
