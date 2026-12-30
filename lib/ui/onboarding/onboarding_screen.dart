import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_constant.dart';
import '../../constant/app_strings.dart';
import '../../constant/font_sizes.dart';
import '../../controllers/onboarding/onboarding_controller.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_button.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with ScreenAnalyticsMixin<OnboardingScreen> {
  final controller = Get.put(OnboardingController());

  @override
  String get analyticsScreenName => AnalyticsScreen.onboardingUnit;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.appBackground,
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            const Spacer(flex: 2),
            Text(
              AppStrings.selectUnitTitle.tr,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.whiteText,
                fontSize: FontSizes.text24,
                fontWeight: FontWeight.w700,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              AppStrings.selectUnitSubtitle.tr,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: FontSizes.text14,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 54),
            Obx(() {
              final unit = controller.selectedUnit.value;
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _UnitCircleButton(
                    label: AppConstant.unitMmol,
                    selected: unit == AppConstant.unitMmol,
                    onTap: () => controller.selectUnit(AppConstant.unitMmol),
                  ),
                  const SizedBox(width: 24),
                  _UnitCircleButton(
                    label: AppConstant.unitMgDl,
                    selected: unit == AppConstant.unitMgDl,
                    onTap: () => controller.selectUnit(AppConstant.unitMgDl),
                  ),
                ],
              );
            }),
            const Spacer(flex: 3),
            CommonButton(
              text: AppStrings.next.tr,
              backgroundColor: AppColors.accentMint,
              height: 52,
              onTap: controller.completeOnboarding,
            ),
            const SizedBox(height: 36),
          ],
        ),
      ),
    );
  }
}

class _UnitCircleButton extends StatelessWidget {
  const _UnitCircleButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: 126,
        height: 126,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? AppColors.tealCard : AppColors.cardSurfaceElevated,
          border: Border.all(
            color: selected ? AppColors.accentMint : AppColors.dividerColor,
            width: selected ? 3 : 1.5,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.accentMint.withValues(alpha: 0.35),
                    blurRadius: 18,
                    spreadRadius: 2,
                  ),
                ]
              : [],
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: selected ? AppColors.whiteText : AppColors.secondaryText,
              fontSize: FontSizes.text22,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
