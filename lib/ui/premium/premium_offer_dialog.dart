import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../constant/app_strings.dart';
import '../../controllers/premium/premium_controller.dart';
import '../../data/models/paywall_flow_model.dart';
import '../../data/models/premium_plan_model.dart';
import '../../services/log_event_manager.dart';
import '../../services/remote_config_service.dart';
import '../../theme/app_colors.dart';
import 'offer_envelope_painters.dart';
import 'paywall_screen.dart';
import 'premium_button.dart';

const offerBarrierColor = Colors.black54;

/// Discounted yearly plan, shown when the paywall is closed without buying.
/// Call only when `PremiumController.shouldShowOffer`.
Future<void> showPremiumOfferDialog(PaywallFlow flow) {
  LogEventManager.logOfferDialog('show');
  return Get.generalDialog<void>(
    barrierDismissible: false,
    barrierLabel: 'PremiumOffer',
    barrierColor: offerBarrierColor,
    transitionDuration: const Duration(milliseconds: 380),
    pageBuilder: (_, _, _) => PremiumOfferDialog(flow: flow),
    transitionBuilder: (_, animation, _, child) => SlideTransition(
      position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(
        CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        ),
      ),
      child: child,
    ),
  );
}

/// An envelope whose letter slides out with the offer on it.
class PremiumOfferDialog extends StatefulWidget {
  const PremiumOfferDialog({super.key, required this.flow});

  /// Decides if and when the X is shown.
  final PaywallFlow flow;

  @override
  State<PremiumOfferDialog> createState() => _PremiumOfferDialogState();
}

class _PremiumOfferDialogState extends State<PremiumOfferDialog>
    with SingleTickerProviderStateMixin {
  final controller = Get.find<PremiumController>();
  late final Worker _worker;
  late final Timer _timer;
  late final AnimationController _letter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
    reverseDuration: const Duration(milliseconds: 260),
  );
  late final Animation<double> _letterSlide = Tween(begin: 1.0, end: 0.0)
      .animate(
        CurvedAnimation(
          parent: _letter,
          curve: const Interval(0.3, 1, curve: Curves.easeOutCubic),
        ),
      );
  int _secondsLeft = RemoteConfigService.offer.timerSeconds;
  bool _closing = false;
  Timer? _closeDelay;
  late bool _showClose =
      widget.flow.offerShowCloseButton &&
      widget.flow.offerCloseButtonDelaySeconds == 0;

  @override
  void initState() {
    super.initState();
    _worker = ever(controller.isPremium, (bool premium) {
      if (premium) _close();
    });
    _letter.forward();
    if (widget.flow.offerShowCloseButton && !_showClose) {
      _closeDelay = Timer(
        Duration(seconds: widget.flow.offerCloseButtonDelaySeconds),
        () => setState(() => _showClose = true),
      );
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_secondsLeft > 0) {
        setState(() => _secondsLeft--);
      } else if (!controller.isBusy.value) {
        // The offer really ends when the time is up.
        _close('timer');
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    _closeDelay?.cancel();
    _worker.dispose();
    _letter.dispose();
    super.dispose();
  }

  /// [source]: `close_button`, `no_thanks` or `timer`; null after buying.
  Future<void> _close([String? source]) async {
    if (_closing) return;
    if (source != null) {
      LogEventManager.logOfferDialog('dismiss_click', source: source);
    }
    _closing = true;
    await _letter.reverse();
    if (mounted) Navigator.of(context).pop();
  }

  String get _timeLeft {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(_secondsLeft ~/ 3600)}:'
        '${two(_secondsLeft % 3600 ~/ 60)}:${two(_secondsLeft % 60)}';
  }

  @override
  Widget build(BuildContext context) {
    final offer = controller.planOf(PremiumPlanType.yearlyOffer);
    if (offer == null) return const SizedBox.shrink();

    // The letter has a fixed height, so very large text would not fit.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.1,
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Sizes below are drawn for a 370 x 606 envelope, made smaller
              // on short screens so the button stays visible.
              final s = math
                  .min(constraints.maxWidth / 370, constraints.maxHeight / 606)
                  .clamp(0.75, 1.2);
              final width = 370 * s;
              return SingleChildScrollView(
                child: SizedBox(
                  width: width,
                  child: Stack(
                    children: [
                      Positioned(
                        top: 166 * s,
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: _EnvelopeBack(scale: s),
                      ),
                      Positioned(
                        top: 0,
                        left: width * 0.07,
                        width: width * 0.86,
                        height: 292 * s,
                        child: AnimatedBuilder(
                          animation: _letterSlide,
                          builder: (_, child) => Transform.translate(
                            offset: Offset(0, 175 * s * _letterSlide.value),
                            child: child,
                          ),
                          child: _Letter(
                            scale: s,
                            timeLeft: _timeLeft,
                            onClose: _showClose
                                ? () => _close('close_button')
                                : null,
                          ),
                        ),
                      ),
                      Positioned(
                        top: 198 * s,
                        left: 0,
                        right: 0,
                        height: 120 * s,
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: EnvelopePocketPainter(offerTint),
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.only(top: 192 * s),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: double.infinity,
                              height: 50 * s,
                              child: CustomPaint(
                                painter: EnvelopePeakPainter(
                                  AppColors.cardSurface,
                                ),
                              ),
                            ),
                            _EnvelopeFront(
                              scale: s,
                              controller: controller,
                              offer: offer,
                              onLater: () => _close('no_thanks'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The accent mixed into the card color: 0 is the accent, 1 the card.
Color offerTint(double t) =>
    Color.lerp(AppColors.accent, AppColors.cardSurface, t)!;

class _EnvelopeBack extends StatelessWidget {
  const _EnvelopeBack({required this.scale});
  final double scale;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28 * scale),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [offerTint(0.3), offerTint(0.5), offerTint(0.7)],
          stops: const [0, 0.35, 1],
        ),
      ),
    );
  }
}

class _Letter extends StatelessWidget {
  const _Letter({
    required this.scale,
    required this.timeLeft,
    required this.onClose,
  });

  final double scale;
  final String timeLeft;

  /// Null hides the X.
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final s = scale;
    final titleStyle = TextStyle(
      color: AppColors.primaryText,
      fontSize: 23 * s,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.3,
    );
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26 * s)),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [offerTint(0.86), offerTint(0.96)],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16 * s, 38 * s, 16 * s, 0),
              child: Column(
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10 * s,
                      vertical: 4 * s,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      AppStrings.offerBadge.tr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.accent,
                        fontSize: 10 * s,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  SizedBox(height: 8 * s),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      children: [
                        Text(
                          AppStrings.offerTitleHighlight.tr,
                          style: titleStyle.copyWith(color: AppColors.accent),
                        ),
                        SizedBox(width: 6 * s),
                        Text(AppStrings.offerTitle.tr, style: titleStyle),
                      ],
                    ),
                  ),
                  SizedBox(height: 5 * s),
                  Text(
                    AppStrings.offerDesc.tr,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 12.5 * s,
                      fontWeight: FontWeight.w500,
                      height: 1.25,
                    ),
                  ),
                  SizedBox(height: 8 * s),
                  _TimerPill(scale: s, timeLeft: timeLeft),
                ],
              ),
            ),
          ),
          if (onClose != null)
            Positioned(
              top: 2 * s,
              right: 2 * s,
              child: IconButton(
                tooltip: AppStrings.close.tr,
                onPressed: onClose,
                icon: Container(
                  width: 30 * s,
                  height: 30 * s,
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.close_rounded,
                    size: 16 * s,
                    color: AppColors.primaryText,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TimerPill extends StatelessWidget {
  const _TimerPill({required this.scale, required this.timeLeft});

  final double scale;
  final String timeLeft;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      color: AppColors.primaryText,
      fontSize: 13.5 * scale,
      fontWeight: FontWeight.w600,
    );
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 18 * scale,
        vertical: 6 * scale,
      ),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              AppStrings.offerEndsIn.tr,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
          SizedBox(width: 6 * scale),
          Text(
            timeLeft,
            style: style.copyWith(
              color: AppColors.accent,
              fontWeight: FontWeight.w800,
              // Equal digit widths: the pill does not jitter every second.
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _EnvelopeFront extends StatelessWidget {
  const _EnvelopeFront({
    required this.scale,
    required this.controller,
    required this.offer,
    required this.onLater,
  });

  final double scale;
  final PremiumController controller;
  final PremiumPlanModel offer;
  final VoidCallback onLater;

  static const _features = [
    (Icons.block_rounded, AppStrings.benefitNoAds),
    (Icons.file_download_outlined, AppStrings.featureExport),
    (Icons.share_rounded, AppStrings.featureShare),
    (Icons.event_available_rounded, AppStrings.featureCancel),
  ];

  @override
  Widget build(BuildContext context) {
    final s = scale;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(18 * s, 12 * s, 18 * s, 14 * s),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28 * s)),
      ),
      child: Column(
        children: [
          _PlanPrice(scale: s, plan: offer),
          SizedBox(height: 20 * s),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, (icon, label)) in _features.indexed) ...[
                  if (index > 0)
                    Container(
                      width: 1,
                      margin: EdgeInsets.symmetric(vertical: 4 * s),
                      color: AppColors.dividerColor,
                    ),
                  Expanded(
                    child: _Feature(scale: s, icon: icon, label: label.tr),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: 20 * s),
          Obx(() {
            final busy = controller.isBusy.value;
            return PremiumButton(
              text: busy ? AppStrings.pleaseWait.tr : AppStrings.claimOffer.tr,
              height: 48 * s,
              enabled: !busy,
              onTap: () {
                LogEventManager.logOfferDialog('claim_click');
                controller.buy(offer);
              },
            );
          }),
          SizedBox(height: 8 * s),
          Text(
            premiumTermsText(offer),
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.secondaryText, fontSize: 11 * s),
          ),
          TextButton(
            onPressed: onLater,
            child: Text(
              AppStrings.noThanks.tr,
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: 14.5 * s,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Plan name with its Google Play price and period in large text.
class _PlanPrice extends StatelessWidget {
  const _PlanPrice({required this.scale, required this.plan});

  final double scale;
  final PremiumPlanModel plan;

  @override
  Widget build(BuildContext context) {
    final (name, period) = premiumPlanLabels(plan.type);
    return Column(
      children: [
        Text(
          name,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.primaryText,
            fontSize: 17 * scale,
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: 2 * scale),
        // Long prices shrink instead of wrapping.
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
                    fontSize: 20 * scale,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            style: TextStyle(
              color: AppColors.accent,
              fontSize: 42 * scale,
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
        ),
      ],
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature({
    required this.scale,
    required this.icon,
    required this.label,
  });

  final double scale;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 4 * scale),
      child: Column(
        children: [
          Container(
            width: 46 * scale,
            height: 46 * scale,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.1),
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.accent.withValues(alpha: 0.25),
              ),
            ),
            child: Icon(icon, size: 23 * scale, color: AppColors.accent),
          ),
          SizedBox(height: 7 * scale),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.primaryText,
              fontSize: 11 * scale,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
