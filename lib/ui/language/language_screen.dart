import 'dart:math' as math;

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
import '../../utils/common_appbar.dart';
import '../../utils/common_button.dart';
import '../../utils/double_back_to_exit.dart';

/// Language picker, used on first launch and from Settings.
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
    return DoubleBackToExit(
      enabled: isFirstTime,
      child: Scaffold(
        backgroundColor: AppColors.appBackground,
        appBar: isFirstTime
            ? null
            : CommonAppBar(
                title: AppStrings.language.tr,
                onBack: goBack,
                backAdKey: backAdKey,
              ),
        body: Column(
          children: [
            if (isFirstTime) const _Header(),
            DynamicAdWidget(
              adLabel: controller.adLabel,
              position: AdPosition.top,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  // Higher for large text and on tablets.
                  mainAxisExtent: math.max(
                    72,
                    MediaQuery.textScalerOf(context)
                                .scale(FontSizes.text15 + FontSizes.text12) *
                            1.5 +
                        14,
                  ),
                ),
                itemCount: controller.languages.length,
                itemBuilder: (context, index) {
                  final lang = controller.languages[index];
                  return Obx(
                    () => _LanguageCard(
                      language: lang,
                      selected: controller.selectedCode.value == lang.code,
                      onTap: () => controller.selectLanguage(lang.code),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: CommonButton(
                text: isFirstTime ? AppStrings.next.tr : AppStrings.save.tr,
                height: 52,
                borderRadius: 16,
                onTap: controller.confirmLanguage,
              ),
            ),
            DynamicAdWidget(
              adLabel: controller.adLabel,
              position: AdPosition.bottom,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: AppColors.premiumGradient,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.translate_rounded,
              color: AppColors.onAccent,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.chooseLanguage.tr,
                  style: TextStyle(
                    color: AppColors.primaryText,
                    fontSize: FontSizes.text20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  AppStrings.chooseLanguageDesc.tr,
                  style: TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: FontSizes.text13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageCard extends StatelessWidget {
  const _LanguageCard({
    required this.language,
    required this.selected,
    required this.onTap,
  });

  final LanguageModel language;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected
            ? Color.alphaBlend(
                AppColors.accent.withValues(alpha: 0.14),
                AppColors.cardSurface,
              )
            : AppColors.cardSurface,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: selected ? AppColors.accent : AppColors.dividerColor,
                width: selected ? 1.8 : 1,
              ),
            ),
            child: Row(
              children: [
                Text(language.flag, style: const TextStyle(fontSize: 26)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        language.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.primaryText,
                          fontSize: FontSizes.text15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        language.englishName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: FontSizes.text12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.accent,
                    size: 20,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
