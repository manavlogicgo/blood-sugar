import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../constant/font_sizes.dart';
import '../../controllers/info/info_controller.dart';
import '../../data/models/blood_sugar_article_model.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/back_ad_pop_scope.dart';
import '../../services/ad_service/dynamic_ad_widget.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../utils/status_bar_color.dart';

class ArticleDetailScreen extends StatefulWidget {
  const ArticleDetailScreen({super.key});

  @override
  State<ArticleDetailScreen> createState() => _ArticleDetailScreenState();
}

class _ArticleDetailScreenState extends State<ArticleDetailScreen>
    with ScreenAnalyticsMixin<ArticleDetailScreen> {
  late final BloodSugarArticleModel article;

  @override
  String get analyticsScreenName => AnalyticsScreen.articleDetail;

  @override
  void initState() {
    article = Get.arguments as BloodSugarArticleModel;
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final library = Get.find<InfoController>().library;
    final isLightHeader = article.darkTitleText;
    final headerTextColor = isLightHeader
        ? AppColors.darkText
        : AppColors.whiteColor;
    final overlayColor = isLightHeader
        ? Colors.black.withValues(alpha: 0.08)
        : Colors.white.withValues(alpha: 0.16);
    final lighterTop = Color.lerp(article.cardColor, Colors.white, 0.14)!;
    final richerBottom = Color.lerp(article.cardColor, Colors.black, 0.06)!;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: lighterTop,
        statusBarIconBrightness: isLightHeader
            ? Brightness.dark
            : Brightness.light,
        statusBarBrightness: isLightHeader ? Brightness.light : Brightness.dark,
      ),
      child: StatusBarColor(
        color: lighterTop,
        child: Scaffold(
          backgroundColor: AppColors.appBackground,
          body: Column(
            children: [
              // Polished curved gradient hero header
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [lighterTop, article.cardColor, richerBottom],
                  ),
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(28),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.22),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top row: pill back button + read label
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Material(
                            color: overlayColor,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: goBack,
                              child: BackAdPopScope(
                                buttonKey: backAdKey,
                                child: Padding(
                                  padding: const EdgeInsets.all(9),
                                  child: Icon(
                                    Icons.arrow_back_rounded,
                                    color: headerTextColor,
                                    size: 22,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (library.badge != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: overlayColor,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.menu_book_rounded,
                                    color: headerTextColor,
                                    size: 13,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    library.badge!,
                                    style: TextStyle(
                                      color: headerTextColor,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Title & elevated icon badge
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Text(
                              article.title,
                              style: TextStyle(
                                color: headerTextColor,
                                fontSize: FontSizes.text24,
                                fontWeight: FontWeight.w900,
                                height: 1.18,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Container(
                            width: 74,
                            height: 74,
                            decoration: BoxDecoration(
                              color: isLightHeader
                                  ? Colors.white.withValues(alpha: 0.42)
                                  : Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: Colors.white.withValues(
                                  alpha: isLightHeader ? 0.65 : 0.3,
                                ),
                                width: 1.2,
                              ),
                            ),
                            child: Icon(
                              article.icon,
                              color: headerTextColor,
                              size: 40,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const DynamicAdWidget(
                adLabel: ADLabelKey.articleDetailBottomAd,
                position: AdPosition.top,
                padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
              ),

              // Article body
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: AppTheme.card(16),
                        child: Text(
                          article.intro,
                          style: TextStyle(
                            color: AppColors.primaryText,
                            fontSize: FontSizes.text14,
                            height: 1.58,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const DynamicAdWidget(
                        adLabel: ADLabelKey.articleDetailBottomAd,
                        position: AdPosition.middle,
                        padding: EdgeInsets.only(bottom: 14),
                      ),
                      ...article.sections.map((section) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: AppTheme.card(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 4,
                                      height: 20,
                                      decoration: BoxDecoration(
                                        color: article.cardColor,
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        section.heading,
                                        style: TextStyle(
                                          color: AppColors.primaryText,
                                          fontSize: FontSizes.text17,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  section.body,
                                  style: TextStyle(
                                    color: AppColors.secondaryText,
                                    fontSize: FontSizes.text14,
                                    height: 1.6,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                      if (library.note case final note?) _Note(note),
                      if (article.sources.isNotEmpty &&
                          library.sourcesLabel != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            '${library.sourcesLabel}: '
                            '${article.sources.join(', ')}',
                            style: TextStyle(
                              color: AppColors.mutedText,
                              fontSize: FontSizes.text12,
                              height: 1.5,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const DynamicAdWidget(
                adLabel: ADLabelKey.articleDetailBottomAd,
                position: AdPosition.bottom,
                padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// That the article is no medical advice.
class _Note extends StatelessWidget {
  const _Note(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: AppColors.accent, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: AppColors.primaryText,
                fontSize: FontSizes.text13,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
