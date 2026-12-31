import 'package:get/get.dart';

import 'app_routes.dart';
import '../ui/home/home_screen.dart';
import '../ui/info/article_detail_screen.dart';
import '../ui/language/language_screen.dart';
import '../ui/onboarding/onboarding_screen.dart';
import '../ui/onboarding/select_unit_screen.dart';
import '../ui/premium/paywall_screen.dart';
import '../ui/record/add_edit_record_screen.dart';
import '../ui/settings/feedback_screen.dart';
import '../ui/settings/unit_screen.dart';
import '../ui/splash/splash_screen.dart';
import '../ui/target_range/edit_target_range_screen.dart';
import '../ui/tracker/history_screen.dart';
import '../ui/uninstall/uninstall_reason_screen.dart';
import '../ui/uninstall/uninstall_retention_screen.dart';
import '../ui/uninstall/uninstall_thank_you_screen.dart';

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
      name: AppRoutes.selectUnit,
      page: () => const SelectUnitScreen(),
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
    GetPage(
      name: AppRoutes.paywall,
      page: () => const PaywallScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.uninstallRetention,
      page: () => const UninstallRetentionScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.uninstallReason,
      page: () => const UninstallReasonScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.uninstallThankYou,
      page: () => const UninstallThankYouScreen(),
      transition: Transition.noTransition,
    ),
  ];
}
