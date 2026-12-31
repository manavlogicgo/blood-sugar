import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../constant/app_strings.dart';
import '../../controllers/home/home_controller.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/dynamic_ad_widget.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../theme/app_colors.dart';
import '../../utils/confirm_sheet.dart';
import '../info/info_screen.dart';
import '../settings/settings_screen.dart';
import '../tracker/tracker_screen.dart';
import 'soft_update_bar.dart';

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

  /// Back returns to the first tab, and asks before leaving the app from there.
  Future<void> _onBack() async {
    if (controller.currentIndex.value != 0) {
      controller.changeTab(0);
      return;
    }
    final exit = await showConfirmSheet(
      context: context,
      name: 'exit_sheet',
      adLabel: ADLabelKey.exitSheetAd,
      icon: Icons.logout_rounded,
      title: AppStrings.exitTitle.tr,
      message: AppStrings.exitMsg.tr,
      confirmText: AppStrings.exit.tr,
    );
    if (exit) await SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: _buildTabs(),
    );
  }

  Widget _buildTabs() {
    return Obx(() {
      final idx = controller.currentIndex.value;
      return Scaffold(
        backgroundColor: AppColors.appBackground,
        body: Column(
          children: [
            const DynamicAdWidget(
              adLabel: ADLabelKey.homeBottom,
              position: AdPosition.top,
            ),
            Expanded(
              child: IndexedStack(
                index: idx,
                children: [
                  // Hidden tabs stay alive but must not spend time on
                  // animations.
                  for (final (i, tab) in _tabs.indexed)
                    TickerMode(enabled: i == idx, child: tab),
                ],
              ),
            ),
            SoftUpdateBar(isFirstTab: idx == 0),
          ],
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: AppColors.bottomNavBackground,
            border: Border(
              top: BorderSide(color: AppColors.dividerColor, width: 0.4),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                BottomNavigationBar(
                  currentIndex: idx,
                  onTap: controller.onTabTap,
                  backgroundColor: AppColors.bottomNavBackground,
                  selectedItemColor: AppColors.accent,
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
                // Below the tabs, with a gap against taps by mistake.
                const DynamicAdWidget(
                  adLabel: ADLabelKey.homeBottom,
                  position: AdPosition.bottom,
                  padding: EdgeInsets.only(top: 6),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}
