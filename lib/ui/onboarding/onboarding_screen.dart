import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_strings.dart';
import '../../constant/font_sizes.dart';
import '../../controllers/onboarding/onboarding_controller.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/dynamic_ad_widget.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_button.dart';
import '../../utils/double_back_to_exit.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with ScreenAnalyticsMixin<OnboardingScreen> {
  final controller = Get.put(OnboardingController());

  @override
  String get analyticsScreenName => controller.page.name;

  void _onPageChanged(int index) {
    controller.onPageChanged(index);
    logAnalyticsView();
  }

  /// Every page has its own ad, above or below everything else.
  Widget _buildAd(AdPosition position, EdgeInsets padding) => Obx(
        () => DynamicAdWidget(
          key: ValueKey(controller.page.adLabel),
          adLabel: controller.page.adLabel,
          position: position,
          padding: padding,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return DoubleBackToExit(child: _buildScreen());
  }

  Widget _buildScreen() {
    return Scaffold(
      backgroundColor: AppColors.appBackground,
      body: SafeArea(
        child: Column(
          children: [
            _buildAd(
              AdPosition.top,
              const EdgeInsets.fromLTRB(16, 12, 16, 0),
            ),
            // Top bar with Skip button (hidden on the final slide)
            SizedBox(
              height: 48,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Obx(() {
                    if (controller.isLastPage) {
                      return const SizedBox.shrink();
                    }
                    return TextButton(
                      onPressed: controller.skip,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.secondaryText,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      child: Text(
                        AppStrings.skip.tr,
                        style: TextStyle(
                          fontSize: FontSizes.text14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),

            // 3 swipeable onboarding slides
            Expanded(
              child: PageView.builder(
                controller: controller.pageController,
                itemCount: OnboardingController.pages.length,
                // Has the next picture ready.
                allowImplicitScrolling: true,
                onPageChanged: _onPageChanged,
                itemBuilder: (context, index) {
                  return _OnboardingSlide(
                    page: OnboardingController.pages[index],
                  );
                },
              ),
            ),

            // Animated page indicator
            Obx(
              () => Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  OnboardingController.pages.length,
                  (index) {
                    final active = controller.currentPage.value == index;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      height: 8,
                      width: active ? 26 : 8,
                      decoration: BoxDecoration(
                        color: active
                            ? AppColors.accentFill
                            : AppColors.dividerColor,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    );
                  },
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Primary action button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Obx(
                () => CommonButton(
                  text: controller.isLastPage
                      ? AppStrings.getStarted.tr
                      : AppStrings.next.tr,
                  backgroundColor: AppColors.accentFill,
                  height: 52,
                  onTap: controller.next,
                ),
              ),
            ),

            _buildAd(
              AdPosition.bottom,
              const EdgeInsets.fromLTRB(16, 16, 16, 0),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _OnboardingSlide extends StatelessWidget {
  const _OnboardingSlide({required this.page});

  final OnboardingPage page;

  @override
  Widget build(BuildContext context) {
    final texts = [
      const SizedBox(height: 20),
      Text(
        page.titleKey.tr,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: AppColors.primaryText,
          fontSize: FontSizes.text24,
          fontWeight: FontWeight.w700,
          height: 1.25,
        ),
      ),
      const SizedBox(height: 10),
      Text(
        page.subtitleKey.tr,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: AppColors.secondaryText,
          fontSize: FontSizes.text14,
          height: 1.45,
        ),
      ),
      const SizedBox(height: 20),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final textSpace = 50 + MediaQuery.textScalerOf(context).scale(125);
          // A large ad on a small phone: scroll instead of a tiny picture.
          if (constraints.maxHeight < textSpace + 130) {
            return SingleChildScrollView(
              child: Column(
                children: [
                  SizedBox(height: 125, child: _Picture(page.image)),
                  ...texts,
                ],
              ),
            );
          }
          return Column(
            children: [Expanded(child: _Picture(page.image)), ...texts],
          );
        },
      ),
    );
  }
}

/// The files are 3:4 with an empty top and bottom, which are left out: more of
/// them when there is less height.
class _Picture extends StatelessWidget {
  const _Picture(this.image);

  static const _ratio = 0.9;
  static const _widestRatio = 1.2;

  final String image;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = math.min(
          constraints.maxHeight,
          constraints.maxWidth / _ratio,
        );
        final width = math.min(constraints.maxWidth, height * _widestRatio);
        return Center(
          child: Container(
            width: width,
            height: height,
            decoration: BoxDecoration(
              color: AppColors.paywallHeroBackground,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: AppColors.dividerColor.withValues(
                  alpha: AppColors.isDark ? 0.3 : 0.7,
                ),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Image.asset(
              image,
              fit: BoxFit.cover,
              // The drawing is a little below the middle.
              alignment: const Alignment(0, 0.1),
              // The file is larger than it is shown.
              cacheWidth:
                  (width * MediaQuery.devicePixelRatioOf(context)).round(),
            ),
          ),
        );
      },
    );
  }
}
