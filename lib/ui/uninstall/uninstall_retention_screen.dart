import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_strings.dart';
import '../../constant/font_sizes.dart';
import '../../routes/app_routes.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../utils/common_button.dart';
import 'uninstall_widgets.dart';

/// "Wait! Before you go": what the user loses. Opened by the app shortcut.
class UninstallRetentionScreen extends StatefulWidget {
  const UninstallRetentionScreen({super.key});

  @override
  State<UninstallRetentionScreen> createState() =>
      _UninstallRetentionScreenState();
}

class _UninstallRetentionScreenState extends State<UninstallRetentionScreen>
    with ScreenAnalyticsMixin<UninstallRetentionScreen> {
  @override
  String get analyticsScreenName => AnalyticsScreen.uninstallRetention;

  bool _leaving = false;

  void _openPerk(String name, {int tab = 0, String? route}) {
    if (_leaving) return;
    _leaving = true;
    LogEventManager.logClick(analyticsScreenName, 'perk', {'perk': name});
    goHome(tab: tab, route: route);
  }

  @override
  Widget build(BuildContext context) {
    return UninstallScaffold(
      adLabel: ADLabelKey.uninstallRetentionNative,
      onBackClick: logBackClick,
      footer: Column(
        children: [
          CommonButton(
            text: AppStrings.uninstallKeep.tr,
            onTap: () {
              LogEventManager.logClick(analyticsScreenName, 'stay');
              goHome();
            },
          ),
          UninstallTextButton(
            text: AppStrings.uninstallContinue.tr,
            onTap: () {
              LogEventManager.logClick(analyticsScreenName, 'continue');
              Get.toNamed(AppRoutes.uninstallReason);
            },
          ),
        ],
      ),
      children: [
        UninstallHeader(
          icon: Icons.sentiment_dissatisfied_rounded,
          title: AppStrings.uninstallWaitTitle.tr,
          message: AppStrings.uninstallWaitDesc.tr,
        ),
        const SizedBox(height: 20),
        Container(
          decoration: AppTheme.card(18),
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              _PerkTile(
                icon: Icons.water_drop_rounded,
                title: AppStrings.perkTrack.tr,
                subtitle: AppStrings.perkTrackDesc.tr,
                onTap: () =>
                    _openPerk('track', route: AppRoutes.addEditRecord),
              ),
              _PerkTile(
                icon: Icons.show_chart_rounded,
                title: AppStrings.perkHistory.tr,
                subtitle: AppStrings.perkHistoryDesc.tr,
                onTap: () => _openPerk('history', route: AppRoutes.history),
              ),
              _PerkTile(
                icon: Icons.track_changes_rounded,
                title: AppStrings.perkRange.tr,
                subtitle: AppStrings.perkRangeDesc.tr,
                onTap: () =>
                    _openPerk('range', route: AppRoutes.editTargetRange),
              ),
              _PerkTile(
                icon: Icons.menu_book_rounded,
                title: AppStrings.perkGuide.tr,
                subtitle: AppStrings.perkGuideDesc.tr,
                onTap: () => _openPerk('guide', tab: 1),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PerkTile extends StatelessWidget {
  const _PerkTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.accent, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: AppColors.primaryText,
                      fontSize: FontSizes.text15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: FontSizes.text13,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              Icons.chevron_right_rounded,
              color: AppColors.secondaryText,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}
