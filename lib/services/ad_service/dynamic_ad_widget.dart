import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/premium/premium_controller.dart';
import 'ad_format.dart';
import 'ad_helper.dart';
import 'ad_label_key.dart';
import 'banner_ad_widget.dart';
import 'native_ad_widget.dart';

/// The ad of [adLabel] inside a screen: a banner or a native ad, whatever
/// Remote Config says. Takes no space when the placement is off.
///
/// A screen puts one of these at every [position] it offers for the placement
/// (see `ADLabelKey.placements`); only the one Remote Config picks is shown.
class DynamicAdWidget extends StatelessWidget {
  const DynamicAdWidget({
    super.key,
    required this.adLabel,
    required this.position,
    this.padding = EdgeInsets.zero,
  });

  final String adLabel;
  final AdPosition position;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final premium = Get.find<PremiumController>();
    // Rebuilds when premium starts, so a visible ad disappears at once.
    return Obx(() {
      if (premium.isPremium.value ||
          !ADHelper.isAdEnable(adLabel) ||
          ADHelper.positionOf(adLabel) != position) {
        return const SizedBox.shrink();
      }
      return switch (ADHelper.formatOf(adLabel)) {
        AdFormat.banner => BannerAdWidget(adLabel: adLabel, padding: padding),
        AdFormat.native => NativeAdWidget(adLabel: adLabel, padding: padding),
        // A full-screen type does not fit inside a screen.
        _ => const SizedBox.shrink(),
      };
    });
  }
}
