import 'package:get/get.dart';
import '../../data/default_articles.dart';
import '../../data/models/blood_sugar_article_model.dart';
import '../../routes/app_routes.dart';
import '../../services/log_event_manager.dart';

class InfoController extends GetxController {
  final List<BloodSugarArticleModel> articles = DefaultArticles.all;

  void openArticle(BloodSugarArticleModel article) {
    LogEventManager.logArticleOpen(id: article.id, title: article.title);
    Get.toNamed(AppRoutes.articleDetail, arguments: article);
  }
}
