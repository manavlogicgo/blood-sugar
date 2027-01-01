import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_constant.dart';
import '../../constant/app_strings.dart';
import '../../constant/font_sizes.dart';
import '../../controllers/settings/settings_controller.dart';
import '../../controllers/tracker/tracker_controller.dart';
import '../../routes/app_routes.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/ad_service/consent_service.dart';
import '../../services/ad_service/dynamic_ad_widget.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../utils/dark_mode_tile.dart';
import '../../utils/rate_us_sheet.dart';
import '../premium/premium_card.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(SettingsController());
    final tracker = Get.find<TrackerController>();

    return Scaffold(
      backgroundColor: AppColors.appBackground,
      body: ListView(
        padding: const EdgeInsets.only(top: 18, bottom: 24),
        children: DynamicAdWidget.withSideSpace([
          const PremiumCard(),
          const DynamicAdWidget(
            adLabel: ADLabelKey.settingsMiddleAd,
            position: AdPosition.top,
            // The card above has a space of its own.
            padding: EdgeInsets.fromLTRB(10, 0, 10, 10),
          ),
          _SectionLabel(AppStrings.settings.tr),
          const SizedBox(height: 8),
          Container(
            decoration: AppTheme.card(16),
            child: Column(
              children: [
                _SettingsTile(
                  icon: Icons.water_drop_outlined,
                  title: AppStrings.sugarTargetRange.tr,
                  onTap: () {
                    LogEventManager.logClick('settings', 'target_range');
                    Get.toNamed(AppRoutes.editTargetRange);
                  },
                ),
                const _SettingsDivider(),
                Obx(
                  () => _SettingsTile(
                    icon: Icons.straighten_rounded,
                    title: AppStrings.unit.tr,
                    trailingText: tracker.unit.value,
                    onTap: () {
                    LogEventManager.logClick('settings', 'unit');
                    Get.toNamed(AppRoutes.unit);
                  },
                  ),
                ),
                const _SettingsDivider(),
                const DarkModeTile(),
                const _SettingsDivider(),
                _SettingsTile(
                  icon: Icons.language_rounded,
                  title: AppStrings.languageOptions.tr,
                  onTap: () {
                    LogEventManager.logClick('settings', 'language');
                    Get.toNamed(
                      AppRoutes.language,
                      arguments: {'isFirstTime': false},
                    );
                  },
                ),
                const _SettingsDivider(),
                _SettingsTile(
                  icon: Icons.file_download_outlined,
                  title: AppStrings.exportAsFile.tr,
                  onTap: controller.exportCsv,
                ),
              ],
            ),
          ),

          const DynamicAdWidget(
            adLabel: ADLabelKey.settingsMiddleAd,
            position: AdPosition.middle,
            padding: DynamicAdWidget.between,
            spaceWithout: 28,
          ),

          _SectionLabel(AppStrings.more.tr),
          const SizedBox(height: 8),
          Container(
            decoration: AppTheme.card(16),
            child: Column(
              children: [
                _SettingsTile(
                  icon: Icons.star_outline_rounded,
                  title: AppStrings.rateUs.tr,
                  onTap: () {
                    LogEventManager.logSettingsRateClick();
                    showRateUsSheet(context);
                  },
                ),
                const _SettingsDivider(),
                _SettingsTile(
                  icon: Icons.share_outlined,
                  title: AppStrings.shareWithFriends.tr,
                  onTap: controller.shareApp,
                ),
                const _SettingsDivider(),
                _SettingsTile(
                  icon: Icons.edit_outlined,
                  title: AppStrings.feedback.tr,
                  onTap: () {
                    LogEventManager.logClick('settings', 'feedback');
                    Get.toNamed(AppRoutes.feedback);
                  },
                ),
                const _SettingsDivider(),
                _SettingsTile(
                  icon: Icons.privacy_tip_outlined,
                  title: AppStrings.privacyPolicy.tr,
                  onTap: () {
                    LogEventManager.logClick('settings', 'privacy');
                    openExternalUrl(privacyPolicyUrl);
                  },
                ),
                const _SettingsDivider(),
                _SettingsTile(
                  icon: Icons.description_outlined,
                  title: AppStrings.termsOfUse.tr,
                  onTap: () {
                    LogEventManager.logClick('settings', 'terms');
                    openExternalUrl(termsAndConditionsUrl);
                  },
                ),
                // Google requires this where the consent message was shown.
                ValueListenableBuilder(
                  valueListenable: ConsentService.privacyOptionsRequired,
                  builder: (_, required, _) => !required
                      ? const SizedBox.shrink()
                      : Column(
                          children: [
                            const _SettingsDivider(),
                            _SettingsTile(
                              icon: Icons.ads_click_rounded,
                              title: AppStrings.adPrivacyOptions.tr,
                              onTap: () {
                                LogEventManager.logClick(
                                  'settings',
                                  'ad_privacy',
                                );
                                ADService.showPrivacyOptions();
                              },
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),

          const DynamicAdWidget(
            adLabel: ADLabelKey.settingsMiddleAd,
            position: AdPosition.bottom,
            padding: DynamicAdWidget.between,
            spaceWithout: 20,
          ),
          Center(
            child: Text(
              AppStrings.version.trParams({'version': appVersion}),
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: FontSizes.text12,
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: TextStyle(
          color: AppColors.secondaryText,
          fontSize: FontSizes.text13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _SettingsDivider extends StatelessWidget {
  const _SettingsDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      color: AppColors.dividerColor,
      height: 1,
      indent: 52,
      endIndent: 16,
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    this.trailingText,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? trailingText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primaryText, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: AppColors.primaryText,
                  fontSize: FontSizes.text15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (trailingText != null)
              Text(
                trailingText!,
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: FontSizes.text14,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
