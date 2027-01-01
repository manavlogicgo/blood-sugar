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
import 'offer_rosette_badge.dart';
import 'paywall_texts.dart';
import 'premium_button.dart';

const offerBarrierColor = Colors.black54;

Map<String, dynamic> get _offerIds {
  final plan = RemoteConfigService.offer.plan;
  return {'plan_id': plan.planId, 'product_id': plan.productId};
}

/// The plan of `offer_dialog_config`, any product, shown when the paywall is closed without buying.
/// Call only when `PremiumController.shouldShowOffer`.
Future<void> showPremiumOfferDialog(PaywallFlow flow) {
  LogEventManager.logOfferDialog('show', _offerIds);
  return Get.generalDialog<void>(
    barrierDismissible: false,
    barrierLabel: 'PremiumOffer',
    barrierColor: offerBarrierColor,
    transitionDuration: const Duration(milliseconds: 380),
    pageBuilder: (_, _, _) =>
        PaywallDirection(child: PremiumOfferDialog(flow: flow)),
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

  /// Also without the "Maybe Later" text, so that nobody gets stuck.
  late final bool _hasClose =
      widget.flow.offerShowCloseButton ||
      RemoteConfigService.offer.text('close_text') == null;

  /// False until the delay of the X is over. "Maybe Later" and the back button
  /// of the phone wait for it too.
  late bool _canClose = widget.flow.offerCloseButtonDelaySeconds == 0;

  @override
  void initState() {
    super.initState();
    _worker = ever(controller.isPremium, (bool premium) {
      if (premium) _close();
    });
    _letter.forward();
    if (!_canClose) {
      _closeDelay = Timer(
        Duration(seconds: widget.flow.offerCloseButtonDelaySeconds),
        () => setState(() => _canClose = true),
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

  /// [source]: `close_button`, `no_thanks`, `timer` or `system` (the back
  /// button of the phone).
  void _logDismiss(String source) =>
      LogEventManager.logOfferDialog('dismiss_click', {
        ..._offerIds,
        'source': source,
      });

  /// [source] is null after buying.
  Future<void> _close([String? source]) async {
    if (_closing) return;
    if (source != null) _logDismiss(source);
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
    // The letter has a fixed height, so very large text would not fit.
    return PopScope(
      canPop: _canClose,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop || _closing) return;
        _closing = true;
        _logDismiss('system');
      },
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.1,
        child: Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Sizes below are drawn for a 370 x 650 envelope, made smaller
                // on short screens so the button stays visible.
                final s = math
                    .min(constraints.maxWidth / 370, constraints.maxHeight / 650)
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
                              onClose: _hasClose && _canClose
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
                              // The price can come while the offer is open.
                              Obx(
                                () => _EnvelopeFront(
                                  scale: s,
                                  controller: controller,
                                  offer: controller.offerPlan,
                                  onLater: _canClose
                                      ? () => _close('no_thanks')
                                      : null,
                                ),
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
    final config = RemoteConfigService.offer;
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
                      remoteText(config.text('badge_text')),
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
                          remoteText(config.text('title_highlight')),
                          style: titleStyle.copyWith(color: AppColors.accent),
                        ),
                        SizedBox(width: 6 * s),
                        Text(
                          remoteText(config.text('title')),
                          style: titleStyle,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 5 * s),
                  Text(
                    remoteText(config.text('subtitle')),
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
                tooltip: paywallStatus(AppStrings.close),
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
              remoteText(RemoteConfigService.offer.text('timer_text')),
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

  /// Null without a price from Google Play.
  final PremiumPlanModel? offer;

  /// Null while the offer cannot be closed yet.
  final VoidCallback? onLater;

  @override
  Widget build(BuildContext context) {
    final s = scale;
    final config = RemoteConfigService.offer;
    final texts = PlanCardTexts(
      config.plan,
      offer,
      controller.offerRegularPlan,
    );
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(18 * s, 12 * s, 18 * s, 14 * s),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28 * s)),
      ),
      child: Column(
        children: [
          _PlanPrice(scale: s, texts: texts),
          SizedBox(height: 20 * s),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, label) in config.features.indexed) ...[
                  if (index > 0)
                    Container(
                      width: 1,
                      margin: EdgeInsets.symmetric(vertical: 4 * s),
                      color: AppColors.dividerColor,
                    ),
                  Expanded(
                    child: _Feature(scale: s, icon: featureIcon(label), label: label),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: 16 * s),
          // Such as "3 days free, then $11.99/year", as on the paywall.
          if (texts.description.isNotEmpty) ...[
            Text(
              texts.description,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.primaryText,
                fontSize: 12 * s,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 6 * s),
          ],
          Obx(() {
            final busy = controller.isBusy.value;
            return PremiumButton(
              text: busy ? paywallStatus(AppStrings.pleaseWait) : texts.button,
              height: 48 * s,
              enabled: !busy,
              onTap: () {
                LogEventManager.logOfferDialog('claim_click', _offerIds);
                final offer = this.offer;
                offer == null
                    ? controller.retryPrice(config.plan.productId)
                    : controller.buy(offer, source: 'offer_dialog');
              },
            );
          }),
          SizedBox(height: 8 * s),
          if (texts.terms.isNotEmpty)
            Text(
              texts.terms,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: 11 * s,
              ),
            ),
          TextButton(
            onPressed: onLater,
            child: Text(
              remoteText(config.text('close_text')),
              style: TextStyle(
                color: AppColors.secondaryText.withValues(
                  alpha: onLater == null ? 0.4 : 1,
                ),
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
  const _PlanPrice({required this.scale, required this.texts});

  final double scale;
  final PlanCardTexts texts;

  @override
  Widget build(BuildContext context) {
    final badge = texts.badge;
    final price = Column(
      children: [
        Text(
          texts.title,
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
              text: texts.price,
              children: [
                TextSpan(
                  text: ' ${texts.priceNote}',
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
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsetsDirectional.fromSTEB(
            12 * scale,
            10 * scale,
            (badge == null ? 12 : 92) * scale,
            10 * scale,
          ),
          decoration: BoxDecoration(
            color: AppColors.accent.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(18 * scale),
            border: Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
          ),
          child: price,
        ),
        if (badge != null)
          PositionedDirectional(
            top: -14 * scale,
            end: -6 * scale,
            child: OfferRosetteBadge(text: badge, width: 92 * scale),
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

  /// Breaks at the space nearest to the middle, so that short and long texts
  /// next to each other look the same.
  static String _onTwoLines(String text) {
    final spaces = [
      for (final match in RegExp(' ').allMatches(text)) match.start,
    ];
    if (spaces.isEmpty) return text;
    int offCenter(int at) => (text.length - 1 - 2 * at).abs();
    final at = spaces.reduce((a, b) => offCenter(b) < offCenter(a) ? b : a);
    return text.replaceRange(at, at + 1, '\n');
  }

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
          // A long word gets smaller instead of a third line.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _onTwoLines(label),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.primaryText,
                fontSize: 11 * scale,
                fontWeight: FontWeight.w600,
                height: 1.25,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
