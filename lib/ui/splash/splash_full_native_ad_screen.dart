import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../constant/app_strings.dart';
import '../../constant/font_sizes.dart';
import '../../theme/app_colors.dart';

/// Full-screen native ad (`full_native`), after splash or between two steps.
/// The ad is already loaded; the "AD" badge is part of its Android layout.
class SplashFullNativeAdScreen extends StatefulWidget {
  const SplashFullNativeAdScreen({super.key, required this.ad});

  final NativeAd ad;

  @override
  State<SplashFullNativeAdScreen> createState() =>
      _SplashFullNativeAdScreenState();
}

class _SplashFullNativeAdScreenState extends State<SplashFullNativeAdScreen> {
  @override
  void dispose() {
    widget.ad.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cardSurface,
      body: Stack(
        children: [
          Positioned.fill(child: AdWidget(ad: widget.ad)),
          PositionedDirectional(
            top: 6,
            end: 12,
            child: Material(
              color: AppColors.cardSurfaceElevated,
              borderRadius: BorderRadius.circular(12),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => Navigator.of(context).pop(),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 9, 8, 9),
                  child: Row(
                    children: [
                      Text(
                        AppStrings.continueBtn.tr,
                        style: TextStyle(
                          color: AppColors.primaryText,
                          fontSize: FontSizes.text14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.primaryText,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
