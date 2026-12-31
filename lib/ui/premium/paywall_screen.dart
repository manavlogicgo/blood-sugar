import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../constant/app_constant.dart';
import '../../constant/app_strings.dart';
import '../../constant/font_sizes.dart';
import '../../controllers/premium/premium_controller.dart';
import '../../data/models/paywall_flow_model.dart';
import '../../data/models/premium_plan_model.dart';
import '../../routes/app_routes.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../services/log_event_manager.dart';
import '../../services/marketing/attribution_service.dart';
import '../../services/remote_config_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/pref_service.dart';
import '../../utils/status_bar_color.dart';
import 'paywall_hero.dart';
import 'premium_button.dart';
import 'premium_offer_dialog.dart';

/// Pass a [PaywallEntry] as route argument; without one it is `inapp`.
class PaywallScreen extends StatefulWidget {
  const PaywallScreen({super.key});

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen>
    with ScreenAnalyticsMixin<PaywallScreen> {
  final controller = Get.find<PremiumController>();
  late final PaywallEntry _entry = switch (Get.arguments) {
    final PaywallEntry entry => entry,
    _ => PaywallEntry.inapp,
  };
  late final PaywallFlow _flow = RemoteConfigService.paywallFlow[_entry];
  Timer? _closeDelay;
  late bool _delayOver = _flow.closeButtonDelaySeconds == 0;
  bool _closing = false;

  @override
  String get analyticsScreenName => AnalyticsScreen.paywall;

  @override
  Map<String, dynamic> get analyticsViewParams => {
    'flow_source': _entry.name,
    'install_source': AttributionService.source.name,
    'paywall_type': _flow.paywallType,
  };

  @override
  void initState() {
    super.initState();
    // After the first frame: loading changes state that build listens to.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!controller.isPremium.value) controller.loadPlans();
    });
    if (!_delayOver) {
      _closeDelay = Timer(
        Duration(seconds: _flow.closeButtonDelaySeconds),
        () => setState(() => _delayOver = true),
      );
    }
  }

  @override
  void dispose() {
    _closeDelay?.cancel();
    super.dispose();
  }

  bool get _canClose {
    if (controller.isPremium.value) return true;
    if (!_delayOver) return false;
    return !_flow.isHardPaywall || _nothingToBuy;
  }

  bool get _showCloseButton =>
      _canClose &&
      (_flow.showCloseButton || controller.isPremium.value || _nothingToBuy);

  /// Nobody may get stuck because Google Play has no plans to sell.
  bool get _nothingToBuy =>
      controller.plans.isEmpty && !controller.isLoadingPlans.value;

  Future<void> _close() async {
    if (_closing || !_canClose) return;
    _closing = true;
    LogEventManager.logPaywall('close_click');
    if (_flow.openOfferOnClose && controller.shouldShowOffer) {
      await controller.markOfferShown();
      // The status bar strip is outside the dialog's dark barrier.
      statusBarBgColor.value = Color.alphaBlend(
        offerBarrierColor,
        AppColors.paywallHeroBackground,
      );
      await showPremiumOfferDialog(_flow);
      if (mounted) statusBarBgColor.value = AppColors.paywallHeroBackground;
      if (controller.isPremium.value) {
        // Bought from the offer: stay and show the success state.
        _closing = false;
        return;
      }
    }
    final firstCloseAd = _entry == PaywallEntry.inapp &&
        _flow.adsOnCloseFirstTime &&
        !PrefService.getBool(
          PrefService.paywallCloseAdShown,
          defaultValue: false,
        );
    if (_flow.adsOnClose || firstCloseAd) {
      // Does nothing for premium users and while ads are off.
      final shown = await ADService.showPaywallCloseAd(_flow.adType);
      if (shown && firstCloseAd) {
        await PrefService.setValue(PrefService.paywallCloseAdShown, true);
      }
    }
    if (!mounted) return;
    if (_entry == PaywallEntry.inapp) {
      Get.back();
    } else {
      Get.offAllNamed(
        _entry == PaywallEntry.reopen && _flow.closeRedirect == 'onboarding'
            ? AppRoutes.onboarding
            : AppRoutes.home,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_flow.blockSystemBack && !controller.isPremium.value) return;
        _close();
      },
      child: StatusBarColor(
        color: AppColors.paywallHeroBackground,
        child: Scaffold(
          backgroundColor: AppColors.appBackground,
          body: Obx(() {
            final premium = controller.isPremium.value;
            return Column(
              children: [
                // Only this part scrolls; plans and the button stay visible.
                Expanded(
                  child: Stack(
                    children: [
                      LayoutBuilder(
                        builder: (_, constraints) => SingleChildScrollView(
                          physics: const ClampingScrollPhysics(),
                          child: _Top(
                            isPremium: premium,
                            // The picture takes what the text leaves free.
                            heroHeight: (constraints.maxHeight - 181.h).clamp(
                              130.h,
                              280.h,
                            ),
                          ),
                        ),
                      ),
                      if (_showCloseButton)
                        Positioned(
                          top: 4.h,
                          right: 8.w,
                          child: _CloseButton(
                            onTap: _close,
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 4.h),
                  child: premium
                      ? PremiumButton(
                          text: AppStrings.manageSubscription.tr,
                          onTap: () {
                            LogEventManager.logPaywall('manage_click');
                            openExternalUrl(
                              AppConstant.manageSubscriptionsUrl,
                            );
                          },
                        )
                      : _BuySection(controller: controller),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: AppStrings.close.tr,
      onPressed: onTap,
      icon: Container(
        width: 30.r,
        height: 30.r,
        decoration: const BoxDecoration(
          color: AppColors.whiteColor,
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.close_rounded, size: 19.r, color: AppColors.darkText),
      ),
    );
  }
}

/// Picture, title over its faded end, and what premium unlocks.
class _Top extends StatelessWidget {
  const _Top({required this.isPremium, required this.heroHeight});

  final bool isPremium;
  final double heroHeight;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        PaywallHero(height: heroHeight),
        Padding(
          padding: EdgeInsets.fromLTRB(24.w, heroHeight - 14.h, 24.w, 4.h),
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text.rich(
                  TextSpan(
                    text: '${AppStrings.paywallTitle.tr} ',
                    children: [
                      TextSpan(
                        text: AppStrings.paywallTitleHighlight.tr,
                        style: TextStyle(color: AppColors.accent),
                      ),
                    ],
                  ),
                  style: TextStyle(
                    color: AppColors.primaryText,
                    fontSize: 26.sp,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              SizedBox(height: 2.h),
              Text(
                isPremium
                    ? AppStrings.premiumActiveDesc.tr
                    : AppStrings.premiumDesc.tr,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 12.5.sp,
                ),
              ),
              SizedBox(height: 10.h),
              // Only list what premium really unlocks in the app.
              _BenefitRow(
                icon: Icons.block_rounded,
                text: AppStrings.benefitNoAds.tr,
              ),
              _BenefitRow(
                icon: Icons.file_download_outlined,
                text: AppStrings.benefitExport.tr,
              ),
              _BenefitRow(
                icon: Icons.share_rounded,
                text: AppStrings.benefitShare.tr,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 3.h),
      child: Row(
        children: [
          Container(
            width: 34.r,
            height: 34.r,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Icon(icon, size: 20.r, color: AppColors.accent),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: AppColors.primaryText,
                fontSize: FontSizes.text14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlansUnavailable extends StatelessWidget {
  const _PlansUnavailable({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Icon(Icons.wifi_off_rounded, color: AppColors.mutedText, size: 32),
          const SizedBox(height: 8),
          Text(
            AppStrings.storeUnavailable.tr,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.secondaryText,
              fontSize: FontSizes.text14,
            ),
          ),
          TextButton(
            onPressed: onRetry,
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
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.percentOff,
    required this.selected,
    required this.onTap,
  });

  final PremiumPlanModel plan;
  final int percentOff;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (title, period) = premiumPlanLabels(plan.type);
    final note = switch (plan.type) {
      PremiumPlanType.yearly || PremiumPlanType.yearlyOffer =>
        AppStrings.planPerMonth.trParams({'price': plan.pricePerMonth}),
      PremiumPlanType.monthly => AppStrings.planMonthlyDesc.tr,
      PremiumPlanType.lifetime => AppStrings.planLifetimeDesc.tr,
    };
    return Semantics(
      selected: selected,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.all(1.5.r),
          decoration: BoxDecoration(
            gradient: selected ? AppColors.premiumGradient : null,
            color: selected ? null : AppColors.dividerColor,
            borderRadius: BorderRadius.circular(16.r),
          ),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
            decoration: BoxDecoration(
              color: selected
                  ? AppColors.cardSurfaceElevated
                  : AppColors.cardSurface,
              borderRadius: BorderRadius.circular(14.5.r),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.primaryText,
                          fontSize: FontSizes.text14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(height: 3.h),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text.rich(
                          TextSpan(
                            text: plan.price,
                            children: [
                              TextSpan(
                                text: ' $period',
                                style: TextStyle(
                                  color: AppColors.secondaryText,
                                  fontSize: FontSizes.text12,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                          style: TextStyle(
                            color: AppColors.primaryText,
                            fontSize: FontSizes.text17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8.w),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: 145.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          note,
                          style: TextStyle(
                            color: AppColors.primaryText,
                            fontSize: 11.5.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (percentOff > 0) ...[
                        SizedBox(height: 4.h),
                        _SaveBadge(percent: percentOff),
                      ],
                    ],
                  ),
                ),
                SizedBox(width: 12.w),
                _RadioDot(selected: selected),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RadioDot extends StatelessWidget {
  const _RadioDot({required this.selected});
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20.r,
      height: 20.r,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? AppColors.accent : AppColors.mutedText,
          width: 1.5.r,
        ),
      ),
      child: selected
          ? Container(
              width: 11.r,
              height: 11.r,
              decoration: BoxDecoration(
                gradient: AppColors.premiumGradient,
                shape: BoxShape.circle,
              ),
            )
          : null,
    );
  }
}

class _SaveBadge extends StatelessWidget {
  const _SaveBadge({required this.percent});
  final int percent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 3.h),
      decoration: BoxDecoration(
        gradient: AppColors.premiumGradient,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Text(
        AppStrings.savePercent.trParams({'percent': '$percent'}),
        style: TextStyle(
          color: AppColors.onAccent,
          fontSize: FontSizes.text10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Name and billing period of a plan; the period is empty for lifetime.
(String, String) premiumPlanLabels(PremiumPlanType type) => switch (type) {
  PremiumPlanType.yearly || PremiumPlanType.yearlyOffer => (
    AppStrings.planYearly.tr,
    AppStrings.perYear.tr,
  ),
  PremiumPlanType.monthly => (
    AppStrings.planMonthly.tr,
    AppStrings.perMonth.tr,
  ),
  PremiumPlanType.lifetime => (AppStrings.planLifetime.tr, ''),
};

/// Price and renewal terms for [plan], shown next to every buy button.
String premiumTermsText(PremiumPlanModel plan) => switch (plan.type) {
  PremiumPlanType.yearly || PremiumPlanType.yearlyOffer =>
    AppStrings.termsYearly.trParams({'price': plan.price}),
  PremiumPlanType.monthly => AppStrings.termsMonthly.trParams({
    'price': plan.price,
  }),
  PremiumPlanType.lifetime => AppStrings.termsLifetime.trParams({
    'price': plan.price,
  }),
};

/// Plans, buy button, terms and links, fixed at the bottom of the paywall.
class _BuySection extends StatelessWidget {
  const _BuySection({required this.controller});
  final PremiumController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final plans = controller.paywallPlans;
      final selected = controller.selectedPlan;
      final monthly = controller.planOf(PremiumPlanType.monthly);
      final busy = controller.isBusy.value;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (plans.isEmpty)
            controller.isLoadingPlans.value
                ? Padding(
                    padding: EdgeInsets.symmetric(vertical: 24.h),
                    child: CircularProgressIndicator(color: AppColors.accent),
                  )
                : _PlansUnavailable(onRetry: () {
                    LogEventManager.logPaywall('retry_click');
                    controller.loadPlans();
                  }),
          for (final plan in plans)
            Padding(
              padding: EdgeInsets.only(bottom: 8.h),
              child: _PlanCard(
                plan: plan,
                percentOff:
                    plan.type == PremiumPlanType.yearly && monthly != null
                    ? plan.percentOff(monthly.rawPrice * 12)
                    : 0,
                selected: selected?.type == plan.type,
                onTap: () {
                  LogEventManager.logPaywall(
                    'plan_select',
                    planId: plan.type.productId,
                  );
                  controller.selectedType.value = plan.type;
                },
              ),
            ),
          SizedBox(height: 2.h),
          PremiumButton(
            text: busy ? AppStrings.pleaseWait.tr : AppStrings.continueBtn.tr,
            enabled: selected != null && !busy,
            onTap: selected == null
                ? null
                : () {
                    LogEventManager.logPaywall(
                      'continue_click',
                      planId: selected.type.productId,
                    );
                    controller.buy(selected);
                  },
          ),
          if (selected != null) ...[
            SizedBox(height: 6.h),
            Text(
              premiumTermsText(selected),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: FontSizes.text11,
              ),
            ),
          ],
          SizedBox(height: 4.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _FooterLink(
                text: AppStrings.restorePurchase.tr,
                onTap: () {
                  LogEventManager.logPaywall('restore_click');
                  controller.restore();
                },
              ),
              const _FooterDivider(),
              _FooterLink(
                text: AppStrings.termsOfUse.tr,
                onTap: () {
                  LogEventManager.logPaywall('terms_click');
                  openExternalUrl(termsAndConditionsUrl);
                },
              ),
              const _FooterDivider(),
              _FooterLink(
                text: AppStrings.privacyPolicy.tr,
                onTap: () {
                  LogEventManager.logPaywall('privacy_click');
                  openExternalUrl(privacyPolicyUrl);
                },
              ),
            ],
          ),
        ],
      );
    });
  }
}

class _FooterLink extends StatelessWidget {
  const _FooterLink({required this.text, required this.onTap});
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 8.h),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              text,
              style: TextStyle(
                color: AppColors.accent,
                fontSize: FontSizes.text11,
                decoration: TextDecoration.underline,
                decorationColor: AppColors.accent,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FooterDivider extends StatelessWidget {
  const _FooterDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 8.w),
      child: Text(
        '|',
        style: TextStyle(
          color: AppColors.mutedText,
          fontSize: FontSizes.text11,
        ),
      ),
    );
  }
}
