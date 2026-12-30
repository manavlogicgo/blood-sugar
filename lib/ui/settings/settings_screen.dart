import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_constant.dart';
import '../../constant/app_strings.dart';
import '../../constant/font_sizes.dart';
import '../../controllers/settings/settings_controller.dart';
import '../../controllers/tracker/tracker_controller.dart';
import '../../routes/app_routes.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/dynamic_ad_widget.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_button.dart';
import '../../utils/rate_us_sheet.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(SettingsController());
    final tracker = Get.find<TrackerController>();

    return Scaffold(
      backgroundColor: AppColors.appBackground,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
        children: [
          // Top Local Backup & Restore card (mirrors Sync & Restore card with no backend)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.cardSurface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: AppColors.cardSurfaceElevated,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.cloud_done_outlined,
                        color: AppColors.whiteText,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.syncAndRestore.tr,
                            style: TextStyle(
                              color: AppColors.whiteText,
                              fontSize: FontSizes.text16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Obx(() {
                            final stamp = controller.lastBackupLabel.value;
                            return Text(
                              stamp.isNotEmpty
                                  ? 'Last backup: $stamp'
                                  : AppStrings.syncAndRestoreDesc.tr,
                              style: TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: FontSizes.text12,
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                CommonButton(
                  text: AppStrings.syncNow.tr,
                  height: 44,
                  backgroundColor: AppColors.accentMint,
                  onTap: controller.backupLocally,
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          _SectionLabel(AppStrings.settings.tr),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: AppColors.cardSurface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                _SettingsTile(
                  icon: Icons.water_drop_outlined,
                  title: AppStrings.sugarTargetRange.tr,
                  onTap: () => Get.toNamed(AppRoutes.editTargetRange),
                ),
                const _SettingsDivider(),
                Obx(
                  () => _SettingsTile(
                    icon: Icons.straighten_rounded,
                    title: AppStrings.unit.tr,
                    trailingText: tracker.unit.value,
                    onTap: () => Get.toNamed(AppRoutes.unit),
                  ),
                ),
                const _SettingsDivider(),
                _SettingsTile(
                  icon: Icons.language_rounded,
                  title: AppStrings.languageOptions.tr,
                  onTap: () => Get.toNamed(
                    AppRoutes.language,
                    arguments: {'isFirstTime': false},
                  ),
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

          const SizedBox(height: 14),
          const DynamicAdWidget(
            placement: ADLabelKey.settingsMiddleAd,
            isNative: true,
          ),
          const SizedBox(height: 14),

          _SectionLabel(AppStrings.more.tr),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: AppColors.cardSurface,
              borderRadius: BorderRadius.circular(16),
            ),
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
                  onTap: () => Get.toNamed(AppRoutes.feedback),
                ),
                const _SettingsDivider(),
                _SettingsTile(
                  icon: Icons.privacy_tip_outlined,
                  title: AppStrings.privacyPolicy.tr,
                  onTap: () => openExternalUrl(privacyPolicyUrl),
                ),
                const _SettingsDivider(),
                _SettingsTile(
                  icon: Icons.description_outlined,
                  title: AppStrings.termsOfUse.tr,
                  onTap: () => openExternalUrl(termsAndConditionsUrl),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          Center(
            child: Text(
              AppStrings.version.trParams({'version': appVersion}),
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: FontSizes.text12,
              ),
            ),
          ),
        ],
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
    return const Divider(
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
            Icon(icon, color: AppColors.whiteText, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: AppColors.whiteText,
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
