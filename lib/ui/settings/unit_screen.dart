import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_constant.dart';
import '../../constant/app_strings.dart';
import '../../constant/font_sizes.dart';
import '../../controllers/tracker/tracker_controller.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_appbar.dart';

class UnitScreen extends StatefulWidget {
  const UnitScreen({super.key});

  @override
  State<UnitScreen> createState() => _UnitScreenState();
}

class _UnitScreenState extends State<UnitScreen>
    with ScreenAnalyticsMixin<UnitScreen> {
  final tracker = Get.find<TrackerController>();

  @override
  String get analyticsScreenName => AnalyticsScreen.unit;

  @override
  Widget build(BuildContext context) {
    const units = [AppConstant.unitMmol, AppConstant.unitMgDl];
    return Scaffold(
      backgroundColor: AppColors.appBackground,
      appBar: CommonAppBar(
        title: AppStrings.unit.tr,
        onBack: () {
          logBackClick();
          Get.back();
        },
      ),
      body: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        itemCount: units.length,
        separatorBuilder: (_, _) =>
            const Divider(color: AppColors.dividerColor, height: 1),
        itemBuilder: (context, index) {
          final u = units[index];
          return Obx(() {
            final selected = tracker.unit.value == u;
            return InkWell(
              onTap: () async {
                await tracker.setUnit(u);
                Get.back();
              },
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 18),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        u,
                        style: TextStyle(
                          color: selected
                              ? AppColors.whiteText
                              : AppColors.secondaryText,
                          fontSize: FontSizes.text17,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                    if (selected)
                      const Icon(
                        Icons.check_rounded,
                        color: AppColors.accentMint,
                        size: 24,
                      ),
                  ],
                ),
              ),
            );
          });
        },
      ),
    );
  }
}
