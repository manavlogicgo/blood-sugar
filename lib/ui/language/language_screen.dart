import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_strings.dart';
import '../../constant/font_sizes.dart';
import '../../controllers/language/language_controller.dart';
import '../../data/models/language_model.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/dynamic_ad_widget.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../theme/app_colors.dart';
import '../../utils/status_bar_color.dart';

class LanguageScreen extends StatefulWidget {
  const LanguageScreen({super.key});

  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen>
    with ScreenAnalyticsMixin<LanguageScreen> {
  late final LanguageController controller;

  @override
  String get analyticsScreenName => controller.isFirstTime
      ? AnalyticsScreen.firstTimeLanguage
      : AnalyticsScreen.settingsLanguage;

  @override
  void initState() {
    controller = Get.put(LanguageController());
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final isFirstTime = controller.isFirstTime;
    return isFirstTime ? _buildFirstTimeView() : _buildSettingsView();
  }

  /// Light-themed first-time language screen matching the reference video.
  Widget _buildFirstTimeView() {
    return StatusBarColor(
      color: AppColors.tealCard,
      child: Scaffold(
        backgroundColor: AppColors.languageLightBg,
        appBar: AppBar(
          backgroundColor: AppColors.tealCard,
          elevation: 0,
          automaticallyImplyLeading: false,
          title: Text(
            AppStrings.language.tr,
            style: TextStyle(
              color: AppColors.whiteText,
              fontSize: FontSizes.text20,
              fontWeight: FontWeight.w700,
            ),
          ),
          actions: [
            IconButton(
              icon: const Icon(
                Icons.check_rounded,
                color: AppColors.whiteText,
                size: 26,
              ),
              onPressed: controller.confirmLanguage,
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                itemCount: LanguageModel.supported.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final lang = LanguageModel.supported[index];
                  return Obx(() {
                    final selected = controller.selectedCode.value == lang.code;
                    return Material(
                      color: selected
                          ? AppColors.tealCard
                          : AppColors.languageLightCard,
                      borderRadius: BorderRadius.circular(12),
                      elevation: selected ? 2 : 0.4,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => controller.selectLanguage(lang.code),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected
                                  ? AppColors.tealCard
                                  : Colors.black.withValues(alpha: 0.06),
                            ),
                          ),
                          child: Row(
                            children: [
                              Text(
                                lang.flag,
                                style: const TextStyle(fontSize: 22),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  lang.name,
                                  style: TextStyle(
                                    color: selected
                                        ? AppColors.whiteText
                                        : AppColors.darkText,
                                    fontSize: FontSizes.text16,
                                    fontWeight: selected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                              if (selected)
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: AppColors.whiteText,
                                  size: 20,
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  });
                },
              ),
            ),
            const DynamicAdWidget(placement: ADLabelKey.languageScreen),
          ],
        ),
      ),
    );
  }

  /// Dark-themed language screen opened from Settings (matching reference video).
  Widget _buildSettingsView() {
    return Scaffold(
      backgroundColor: AppColors.appBackground,
      appBar: AppBar(
        backgroundColor: AppColors.appBackground,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.whiteText),
          onPressed: () {
            logBackClick();
            Get.back();
          },
        ),
        title: Text(
          AppStrings.language.tr,
          style: TextStyle(
            color: AppColors.whiteText,
            fontSize: FontSizes.text20,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: LanguageModel.supported.length,
        separatorBuilder: (_, _) =>
            const Divider(color: AppColors.dividerColor, height: 1),
        itemBuilder: (context, index) {
          final lang = LanguageModel.supported[index];
          return Obx(() {
            final selected = controller.selectedCode.value == lang.code;
            return InkWell(
              onTap: () {
                controller.selectLanguage(lang.code);
                controller.confirmLanguage();
              },
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 16),
                child: Row(
                  children: [
                    Text(lang.flag, style: const TextStyle(fontSize: 20)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        lang.name,
                        style: TextStyle(
                          color: selected
                              ? AppColors.whiteText
                              : AppColors.secondaryText,
                          fontSize: FontSizes.text16,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w400,
                        ),
                      ),
                    ),
                    if (selected)
                      const Icon(
                        Icons.check_rounded,
                        color: AppColors.accentMint,
                        size: 22,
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
