import 'package:get/get.dart';

import 'app_routes.dart';
import '../ui/home/home_screen.dart';
import '../ui/info/article_detail_screen.dart';
import '../ui/language/language_screen.dart';
import '../ui/onboarding/onboarding_screen.dart';
import '../ui/record/add_edit_record_screen.dart';
import '../ui/settings/feedback_screen.dart';
import '../ui/settings/unit_screen.dart';
import '../ui/splash/splash_screen.dart';
import '../ui/target_range/edit_target_range_screen.dart';
import '../ui/tracker/history_screen.dart';

class AppPages {
  AppPages._();

  static const initial = AppRoutes.splash;

  static final unknown = GetPage(
    name: AppRoutes.splash,
    page: () => const SplashScreen(),
    transition: Transition.noTransition,
  );

  static final pages = [
    GetPage(
      name: AppRoutes.splash,
      page: () => const SplashScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.language,
      page: () => const LanguageScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.onboarding,
      page: () => const OnboardingScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.home,
      page: () => const HomeScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.history,
      page: () => const HistoryScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.addEditRecord,
      page: () => const AddEditRecordScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.editTargetRange,
      page: () => const EditTargetRangeScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.articleDetail,
      page: () => const ArticleDetailScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.unit,
      page: () => const UnitScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.feedback,
      page: () => const FeedbackScreen(),
      transition: Transition.noTransition,
    ),
  ];
}
