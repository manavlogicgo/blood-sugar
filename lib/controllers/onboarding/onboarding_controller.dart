import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_assets.dart';
import '../../constant/app_strings.dart';
import '../../routes/app_routes.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/log_event_manager.dart';

/// One onboarding page. [name] is used for its events and is its ad placement.
class OnboardingPage {
  const OnboardingPage({
    required this.name,
    required this.adLabel,
    required this.nextPageAdLabel,
    required this.image,
    required this.titleKey,
    required this.subtitleKey,
  });

  final String name;
  final String adLabel;
  final String nextPageAdLabel;
  final String image;
  final String titleKey;
  final String subtitleKey;
}

/// Three pages about the app; the unit screen follows.
class OnboardingController extends GetxController {
  static const pages = <OnboardingPage>[
    OnboardingPage(
      name: AnalyticsScreen.onboarding1,
      adLabel: ADLabelKey.onboarding1,
      nextPageAdLabel: ADLabelKey.onboarding1NextPage,
      image: AppAssets.onboarding1,
      titleKey: AppStrings.onboardingTitle1,
      subtitleKey: AppStrings.onboardingSubtitle1,
    ),
    OnboardingPage(
      name: AnalyticsScreen.onboarding2,
      adLabel: ADLabelKey.onboarding2,
      nextPageAdLabel: ADLabelKey.onboarding2NextPage,
      image: AppAssets.onboarding2,
      titleKey: AppStrings.onboardingTitle2,
      subtitleKey: AppStrings.onboardingSubtitle2,
    ),
    OnboardingPage(
      name: AnalyticsScreen.onboarding3,
      adLabel: ADLabelKey.onboarding3,
      nextPageAdLabel: ADLabelKey.onboarding3NextPage,
      image: AppAssets.onboarding3,
      titleKey: AppStrings.onboardingTitle3,
      subtitleKey: AppStrings.onboardingSubtitle3,
    ),
  ];

  final pageController = PageController();
  final currentPage = 0.obs;

  OnboardingPage get page => pages[currentPage.value];
  bool get isLastPage => currentPage.value == pages.length - 1;

  /// True from a tap on the button until the next page is there.
  bool _moving = false;

  void onPageChanged(int index) {
    final previous = currentPage.value;
    currentPage.value = index;
    // The button shows its ad before the page moves.
    if (!_moving && index > previous) {
      ADService.showActionAd(pages[previous].nextPageAdLabel);
    }
  }

  Future<void> next() async {
    if (_moving) return;
    _moving = true;
    final from = page;
    LogEventManager.logClick(from.name, 'next');
    if (!await ADService.showCtaForceAd(from.adLabel)) {
      await ADService.showActionAd(from.nextPageAdLabel);
    }
    if (isClosed) return;
    if (isLastPage) {
      _openUnit();
      return;
    }
    await pageController.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
    _moving = false;
  }

  void skip() {
    if (_moving) return;
    _moving = true;
    LogEventManager.logClick(page.name, 'skip');
    _openUnit();
  }

  void _openUnit() => Get.offAllNamed(AppRoutes.selectUnit);

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }
}
