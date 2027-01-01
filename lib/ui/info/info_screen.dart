import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_strings.dart';
import '../../constant/font_sizes.dart';
import '../../controllers/info/info_controller.dart';
import '../../data/models/blood_sugar_article_model.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/ad_service/dynamic_ad_widget.dart';
import '../../services/log_event_manager.dart';
import '../../services/remote_config_service.dart';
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
            // The articles can also come after the app was opened.
            child: ValueListenableBuilder(
              valueListenable: RemoteConfigService.updates,
              builder: (_, _, _) {
                final articles = controller.library.articles;
                return articles.isEmpty
                    ? const _NoArticles()
                    : _ArticleList(controller: controller, articles: articles);
              },
            ),
          ),
          const _InfoAd(AdPosition.bottom),
        ],
      ),
    );
  }
}

class _ArticleList extends StatelessWidget {
  const _ArticleList({required this.controller, required this.articles});

  final InfoController controller;
  final List<BloodSugarArticleModel> articles;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.only(top: 4, bottom: 20),
      itemCount: articles.length,
      separatorBuilder: (_, index) => index == 1
          ? const _InfoAd(AdPosition.middle)
          : const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final article = articles[index];
        final titleColor = article.darkTitleText
            ? AppColors.darkText
            : AppColors.whiteColor;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Material(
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
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        article.title,
                        // Some languages need more room.
                        maxLines: 3,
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
                      child: Icon(article.icon, color: titleColor, size: 36),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// While Remote Config has no articles. They appear by themselves when they
/// come late; the button asks for them again.
class _NoArticles extends StatefulWidget {
  const _NoArticles();

  @override
  State<_NoArticles> createState() => _NoArticlesState();
}

class _NoArticlesState extends State<_NoArticles> {
  bool _loading = false;

  Future<void> _load() async {
    setState(() => _loading = true);
    await RemoteConfigService.refresh();
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Center(child: CircularProgressIndicator(color: AppColors.accent));
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.menu_book_rounded, color: AppColors.mutedText, size: 44),
            const SizedBox(height: 12),
            Text(
              AppStrings.articlesUnavailable.tr,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: FontSizes.text14,
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                LogEventManager.logClick('info', 'retry');
                _load();
              },
              child: Text(
                AppStrings.retry.tr,
                style: TextStyle(
                  color: AppColors.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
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
        ? DynamicAdWidget.between
        : DynamicAdWidget.atEdge,
    spaceWithout: position == AdPosition.middle ? 12 : 0,
  );
}
