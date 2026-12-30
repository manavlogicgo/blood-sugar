import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_strings.dart';
import '../../controllers/home/home_controller.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../theme/app_colors.dart';
import '../info/info_screen.dart';
import '../settings/settings_screen.dart';
import '../tracker/tracker_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with ScreenAnalyticsMixin<HomeScreen> {
  final controller = Get.put(HomeController());

  @override
  String get analyticsScreenName => AnalyticsScreen.home;

  static const _tabs = [
    TrackerScreen(),
    InfoScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final idx = controller.currentIndex.value;
      return Scaffold(
        backgroundColor: AppColors.appBackground,
        body: IndexedStack(index: idx, children: _tabs),
        bottomNavigationBar: Container(
          decoration: const BoxDecoration(
            color: AppColors.bottomNavBackground,
            border: Border(
              top: BorderSide(color: AppColors.dividerColor, width: 0.4),
            ),
          ),
          child: BottomNavigationBar(
            currentIndex: idx,
            onTap: controller.changeTab,
            backgroundColor: AppColors.bottomNavBackground,
            selectedItemColor: AppColors.whiteText,
            unselectedItemColor: AppColors.secondaryText,
            type: BottomNavigationBarType.fixed,
            selectedFontSize: 12,
            unselectedFontSize: 12,
            elevation: 0,
            items: [
              BottomNavigationBarItem(
                icon: const Icon(Icons.water_drop_outlined),
                activeIcon: const Icon(Icons.water_drop_rounded),
                label: AppStrings.navTracker.tr,
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.menu_book_outlined),
                activeIcon: const Icon(Icons.menu_book_rounded),
                label: AppStrings.navInfo.tr,
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.settings_outlined),
                activeIcon: const Icon(Icons.settings_rounded),
                label: AppStrings.navSettings.tr,
              ),
            ],
          ),
        ),
      );
    });
  }
}
