import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_constant.dart';
import '../../constant/app_strings.dart';
import '../../constant/font_sizes.dart';
import '../../controllers/onboarding/select_unit_controller.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/dynamic_ad_widget.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_button.dart';
import '../../utils/double_back_to_exit.dart';

class SelectUnitScreen extends StatefulWidget {
  const SelectUnitScreen({super.key});

  @override
  State<SelectUnitScreen> createState() => _SelectUnitScreenState();
}

class _SelectUnitScreenState extends State<SelectUnitScreen>
    with ScreenAnalyticsMixin<SelectUnitScreen> {
  final controller = Get.put(SelectUnitController());

  @override
  String get analyticsScreenName => AnalyticsScreen.unitScreen;

  @override
  Widget build(BuildContext context) {
    return DoubleBackToExit(
      child: Scaffold(
        backgroundColor: AppColors.appBackground,
        body: Column(
          children: [
            const DynamicAdWidget(
              adLabel: ADLabelKey.unitScreen,
              position: AdPosition.top,
              padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
            ),
            // Scrolls on small phones when a large ad takes the space.
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: Align(
                      alignment: const Alignment(0, -0.2),
                      child: _buildContent(
                        // A large ad on a small phone.
                        gap: constraints.maxHeight < 330 ? 20 : 54,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: CommonButton(
                text: AppStrings.next.tr,
                backgroundColor: AppColors.accentFill,
                height: 52,
                onTap: controller.complete,
              ),
            ),
            const DynamicAdWidget(
              adLabel: ADLabelKey.unitScreen,
              position: AdPosition.bottom,
              padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
            ),
            const SizedBox(height: 36),
          ],
        ),
      ),
    );
  }

  Widget _buildContent({required double gap}) {
    return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              AppStrings.selectUnitTitle.tr,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.primaryText,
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
            SizedBox(height: gap),
            Obx(() {
              final unit = controller.selectedUnit.value;
              // Smaller on a very narrow phone.
              return FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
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
                ),
              );
            }),
          ],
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
          color: selected ? AppColors.accentFill : AppColors.cardSurfaceElevated,
          border: Border.all(
            color: selected ? AppColors.accent : AppColors.dividerColor,
            width: selected ? 3 : 1.5,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.accent.withValues(alpha: 0.35),
                    blurRadius: 18,
                    spreadRadius: 2,
                  ),
                ]
              : [],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Center(
          // Text is larger on a tablet, the circle is not.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(
                color: selected ? AppColors.onAccent : AppColors.secondaryText,
                fontSize: FontSizes.text22,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
