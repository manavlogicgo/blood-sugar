import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_strings.dart';
import '../../constant/font_sizes.dart';
import '../../controllers/splash/splash_controller.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../theme/app_colors.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with ScreenAnalyticsMixin<SplashScreen> {
  @override
  String get analyticsScreenName => AnalyticsScreen.splash;

  @override
  void initState() {
    super.initState();
    Get.put(SplashController());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.appBackground,
      body: Center(
        child: Column(
          children: [
            const Spacer(flex: 3),
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: AppColors.tealCard.withValues(alpha: 0.16),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.accentMint.withValues(alpha: 0.5),
                  width: 2,
                ),
              ),
              child: const Icon(
                Icons.water_drop_rounded,
                color: AppColors.accentMint,
                size: 44,
              ),
            ),
            const SizedBox(height: 24),
            const SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                strokeWidth: 2.6,
                color: AppColors.accentMint,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              AppStrings.welcomeBack.tr,
              style: TextStyle(
                color: AppColors.whiteText,
                fontSize: FontSizes.text16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const Spacer(flex: 4),
            Text(
              AppStrings.bloodSugar.tr,
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: FontSizes.text13,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.6,
              ),
            ),
            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }
}
