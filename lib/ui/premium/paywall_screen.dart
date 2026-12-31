import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../constant/app_constant.dart';
import '../../constant/app_strings.dart';
import '../../constant/font_sizes.dart';
import '../../controllers/premium/premium_controller.dart';
import '../../data/models/paywall_flow_model.dart';
import '../../routes/app_routes.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../services/log_event_manager.dart';
import '../../services/marketing/attribution_service.dart';
import '../../services/notifications/local_notification_service.dart';
import '../../services/remote_config_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/pref_service.dart';
import '../../utils/status_bar_color.dart';
import 'paywall_buy_section.dart';
import 'paywall_hero.dart';
import 'paywall_texts.dart';
import 'premium_button.dart';
import 'premium_offer_dialog.dart';

/// Pass a [PaywallEntry] as route argument; without one it is `inapp`. Or
/// `{'product_id': ...}` for `inapp` with that plan selected.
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
  final String? _select = switch (Get.arguments) {
    {'product_id': final String id} => id,
    _ => null,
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
    'paywall_id': RemoteConfigService.paywall.id,
    'rc_key': RemoteConfigService.paywallKey,
  };

  @override
  void initState() {
    controller.paywallSource = _entry;
    super.initState();
    LogEventManager.logPaywallShow(_entry.name, analyticsViewParams);
    // After the first frame: loading changes state that build listens to.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!controller.isPremium.value) controller.loadPlans(select: _select);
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
      !controller.hasPlansForSale &&
      !controller.isLoadingPlans.value;

  Future<void> _close([BackSource source = BackSource.button]) async {
    if (_closing || !_canClose) return;
    _closing = true;
    LogEventManager.logPaywall('close_click', {
      'source': source.name,
      'paywall_source': _entry.name,
    });
    final hasOffer = _flow.openOfferOnClose && controller.shouldShowOffer;
    if (hasOffer) {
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
    if (!controller.isPremium.value) {
      unawaited(LocalNotificationService.onPaywallClosed(fromOffer: hasOffer));
    }
    final firstCloseAd =
        _entry == PaywallEntry.inapp &&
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
        _close(BackSource.system);
      },
      child: StatusBarColor(
        color: AppColors.paywallHeroBackground,
        child: PaywallDirection(
          child: Scaffold(
            backgroundColor: AppColors.appBackground,
            body: Obx(() {
              final premium = controller.isPremium.value;
              // The texts may arrive from Remote Config together with the plans.
              controller.isLoadingPlans.value;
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
                            child: _CloseButton(onTap: _close),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 4.h),
                    child: premium
                        ? PremiumButton(
                            text: paywallStatus(AppStrings.manageSubscription),
                            onTap: () {
                              LogEventManager.logPaywall('manage_click');
                              openExternalUrl(
                                AppConstant.manageSubscriptionsUrl,
                              );
                            },
                          )
                        : PaywallBuySection(controller: controller),
                  ),
                ],
              );
            }),
          ),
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
      tooltip: paywallStatus(AppStrings.close),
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
    final config = RemoteConfigService.paywall;
    final title = remoteText(config.text('screen_title'));
    // The last word is colored.
    final lastWord = title.lastIndexOf(' ') + 1;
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
                    text: title.substring(0, lastWord),
                    children: [
                      TextSpan(
                        text: title.substring(lastWord),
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
                    ? paywallStatus(AppStrings.premiumActiveDesc)
                    : remoteText(config.text('screen_subtitle')),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 12.5.sp,
                ),
              ),
              SizedBox(height: 10.h),
              for (final text in config.benefits)
                _BenefitRow(icon: featureIcon(text), text: text),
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
