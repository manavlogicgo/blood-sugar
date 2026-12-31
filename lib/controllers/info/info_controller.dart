import 'package:get/get.dart';

import '../../data/models/blood_sugar_article_model.dart';
import '../../localization/app_translations.dart';
import '../../routes/app_routes.dart';
import '../../services/log_event_manager.dart';
import '../../services/remote_config_service.dart';

class InfoController extends GetxController {
  /// In the language the app is in now.
  ArticleLibrary get library =>
      RemoteConfigService.articlesIn(AppTranslations.codeOf(Get.locale));

  void openArticle(BloodSugarArticleModel article) {
    // Two fast taps must not open it twice.
    if (Get.currentRoute == AppRoutes.articleDetail) return;
    LogEventManager.logArticleOpen(
      id: article.id,
      title: article.englishTitle,
    );
    Get.toNamed(AppRoutes.articleDetail, arguments: article);
  }
}
