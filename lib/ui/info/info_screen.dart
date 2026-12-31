import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_strings.dart';
import '../../constant/font_sizes.dart';
import '../../controllers/info/info_controller.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/ad_service/dynamic_ad_widget.dart';
import '../../theme/app_colors.dart';

class InfoScreen extends StatelessWidget {
  const InfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(InfoController());
    return Scaffold(
      backgroundColor: AppColors.appBackground,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
            child: Text(
              AppStrings.infoAndKnowledge.tr,
              style: TextStyle(
                color: AppColors.primaryText,
                fontSize: FontSizes.text22,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
              ),
            ),
          ),
          const _InfoAd(AdPosition.top),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              itemCount: controller.articles.length,
              separatorBuilder: (_, index) => index == 1
                  ? const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: _InfoAd(AdPosition.middle),
                    )
                  : const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final article = controller.articles[index];
                final titleColor = article.darkTitleText
                    ? AppColors.darkText
                    : AppColors.whiteColor;
                return Material(
                  color: article.cardColor,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      ADService.showInterstitial(
                        ADLabelKey.infoItemTap,
                        onComplete: () => controller.openArticle(article),
                      );
                    },
                    child: Container(
                      height: 98,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              article.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: titleColor,
                                fontSize: FontSizes.text17,
                                fontWeight: FontWeight.w800,
                                height: 1.25,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            width: 66,
                            height: 66,
                            decoration: BoxDecoration(
                              color: article.darkTitleText
                                  ? Colors.black.withValues(alpha: 0.1)
                                  : Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              article.icon,
                              color: titleColor,
                              size: 36,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const _InfoAd(AdPosition.bottom),
        ],
      ),
    );
  }
}

class _InfoAd extends StatelessWidget {
  const _InfoAd(this.position);

  final AdPosition position;

  @override
  Widget build(BuildContext context) => DynamicAdWidget(
        adLabel: ADLabelKey.infoMiddleAd,
        position: position,
        padding: position == AdPosition.middle
            ? const EdgeInsets.only(bottom: 12)
            : const EdgeInsets.fromLTRB(16, 4, 16, 8),
      );
}
