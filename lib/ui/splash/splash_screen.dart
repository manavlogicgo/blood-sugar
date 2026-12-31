import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_assets.dart';
import '../../constant/app_constant.dart';
import '../../constant/font_sizes.dart';
import '../../controllers/splash/splash_controller.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../theme/app_colors.dart';
import '../../utils/double_back_to_exit.dart';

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
    return DoubleBackToExit(
      child: Scaffold(
        backgroundColor: AppColors.appBackground,
        body: Center(
          child: Column(
            children: [
              const Spacer(flex: 3),
              ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: Image.asset(
                  AppAssets.logo,
                  width: 124,
                  height: 124,
                  // The file is much larger than it is shown.
                  cacheWidth:
                      (124 * MediaQuery.devicePixelRatioOf(context)).round(),
                ),
              ),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  splashAppName,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.primaryText,
                    fontSize: FontSizes.text28,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                  ),
                ),
              ),
              const Spacer(flex: 4),
              // Runs until the next screen opens.
              SizedBox(
                width: 170,
                child: LinearProgressIndicator(
                  minHeight: 4,
                  borderRadius: BorderRadius.circular(2),
                  color: AppColors.accent,
                  backgroundColor: AppColors.accent.withValues(alpha: 0.18),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
