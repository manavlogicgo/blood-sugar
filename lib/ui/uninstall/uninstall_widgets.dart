import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/font_sizes.dart';
import '../../controllers/home/home_controller.dart';
import '../../routes/app_routes.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/dynamic_ad_widget.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_appbar.dart';

/// Leaves the uninstall screens for [tab] of home, which is not open yet when
/// the shortcut started the app. [route] is opened above it.
Future<void> goHome({int tab = 0, String? route}) async {
  if (Get.isRegistered<HomeController>()) {
    Get.until((route) => route.isFirst);
    Get.find<HomeController>().changeTab(tab);
  } else {
    unawaited(Get.offAllNamed(AppRoutes.home, arguments: {'tab': tab}));
    // Home must be there first. GetX would give its controller to [route] and
    // delete it on the way back.
    if (route != null) await WidgetsBinding.instance.endOfFrame;
  }
  if (route != null) unawaited(Get.toNamed(route));
}

/// Layout of the uninstall screens: scrolling [children], a fixed [footer]
/// and the ad. Back without a screen below opens home.
class UninstallScaffold extends StatelessWidget {
  const UninstallScaffold({
    super.key,
    required this.adLabel,
    required this.onBackClick,
    required this.footer,
    required this.children,
    this.backToHome = false,
  });

  final String adLabel;
  final VoidCallback onBackClick;
  final Widget footer;
  final List<Widget> children;

  /// Back always opens home, not the screen below.
  final bool backToHome;

  @override
  Widget build(BuildContext context) {
    final canPop = !backToHome && Navigator.of(context).canPop();
    // While typing, the note needs the space of the ad.
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    Widget ad(AdPosition position, EdgeInsets padding) => Visibility(
          visible: !typing,
          // Keeps the loaded ad.
          maintainState: true,
          child: DynamicAdWidget(
            adLabel: adLabel,
            position: position,
            padding: padding,
          ),
        );
    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) goHome();
      },
      child: Scaffold(
        backgroundColor: AppColors.appBackground,
        appBar: CommonAppBar(
          title: '',
          onBack: () {
            onBackClick();
            canPop ? Get.back() : goHome();
          },
        ),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              ad(AdPosition.top, const EdgeInsets.fromLTRB(16, 4, 16, 4)),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  children: children,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: footer,
              ),
              ad(AdPosition.bottom, const EdgeInsets.fromLTRB(16, 4, 16, 8)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Icon, title and message in the middle.
class UninstallHeader extends StatelessWidget {
  const UninstallHeader({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.6, end: 1),
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutBack,
          builder: (_, scale, child) =>
              Transform.scale(scale: scale, child: child),
          child: Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              gradient: AppColors.premiumGradient,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.onAccent, size: 42),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.primaryText,
            fontSize: FontSizes.text22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.secondaryText,
            fontSize: FontSizes.text14,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

class UninstallTextButton extends StatelessWidget {
  const UninstallTextButton({
    super.key,
    required this.text,
    required this.onTap,
  });

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      child: Text(
        text,
        style: TextStyle(
          color: AppColors.secondaryText,
          fontSize: FontSizes.text14,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
