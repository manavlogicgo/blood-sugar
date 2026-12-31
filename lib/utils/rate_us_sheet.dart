import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../constant/app_constant.dart';
import '../constant/app_strings.dart';
import '../constant/font_sizes.dart';
import '../data/models/rate_us_config_model.dart';
import '../routes/app_routes.dart';
import '../services/log_event_manager.dart';
import '../services/rate_us_service.dart';
import '../theme/app_colors.dart';
import 'app_sheet.dart';
import 'common_button.dart';

/// High ratings open Google Play and low ones the feedback screen, unless
/// Remote Config `rate_us_config` says otherwise.
Future<void> showRateUsSheet(BuildContext context) async {
  LogEventManager.logRateUsSheetShow();
  final stars = await showAppSheet<int>(
    context: context,
    builder: (_) => const _RateUsSheet(),
  );
  if (stars == null) {
    LogEventManager.logEvent('rate_us_sheet_close');
    return;
  }
  await RateUsService.saveRating(stars);
  switch (RateUsService.actionFor(stars)) {
    case RateUsAction.store:
      await openStoreListing();
    case RateUsAction.feedback:
      Get.toNamed(AppRoutes.feedback, arguments: {'stars': stars});
  }
}

class _RateUsSheet extends StatefulWidget {
  const _RateUsSheet();

  @override
  State<_RateUsSheet> createState() => _RateUsSheetState();
}

class _RateUsSheetState extends State<_RateUsSheet>
    with TickerProviderStateMixin {
  static const _faces = ['🤩', '😞', '😕', '🙂', '😄', '😍'];
  static const _labels = [
    AppStrings.rateLabel1,
    AppStrings.rateLabel2,
    AppStrings.rateLabel3,
    AppStrings.rateLabel4,
    AppStrings.rateLabel5,
  ];

  int _stars = 0;

  /// The stars come in one after the other when the sheet opens.
  late final _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  /// Runs on every tap: the picked stars and the face bounce.
  late final _tap = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );

  @override
  void dispose() {
    _intro.dispose();
    _tap.dispose();
    super.dispose();
  }

  void _select(int stars) {
    LogEventManager.logRateUsStarSelect(stars);
    setState(() => _stars = stars);
    _tap.forward(from: 0);
  }

  Color get _moodColor => switch (_stars) {
        0 => AppColors.accent,
        1 => AppColors.statusDiabetes,
        2 || 3 => AppColors.statusPreDiabetes,
        _ => AppColors.statusNormal,
      };

  /// 0 -> 1 -> 0 while [t] goes from [start] to [start] + 0.5.
  static double _bump(double t, double start) =>
      math.sin(((t - start) / 0.5).clamp(0.0, 1.0) * math.pi);

  @override
  Widget build(BuildContext context) {
    final toFeedback = _stars > 0 &&
        RateUsService.actionFor(_stars) == RateUsAction.feedback;
    return AppSheet(
      color: AppColors.cardSurface,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(width: 180, height: 116, child: _buildFace()),
          const SizedBox(height: 10),
          Text(
            AppStrings.rateAskTitle.tr,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.primaryText,
              fontSize: FontSizes.text22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          // Empty until a star is picked. The sheet grows upwards, so the
          // stars stay under the finger.
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            alignment: Alignment.bottomCenter,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween(begin: 0.8, end: 1.0).animate(animation),
                  child: child,
                ),
              ),
              child: _stars == 0 ? const SizedBox.shrink() : _buildLabel(),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [for (var i = 1; i <= 5; i++) _buildStar(i)],
          ),
          const SizedBox(height: 22),
          CommonButton(
            text: toFeedback
                ? AppStrings.submit.tr
                : AppStrings.rateOnPlay.tr,
            enabled: _stars > 0,
            borderRadius: 14,
            onTap: () {
              LogEventManager.logRateUsSubmit(_stars);
              Navigator.of(context).pop(_stars);
            },
          ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              AppStrings.noThanks.tr,
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: FontSizes.text14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFace() {
    return AnimatedBuilder(
      animation: _tap,
      builder: (_, child) => CustomPaint(
        painter: _BurstPainter(
          progress: RateUsService.isHighRating(_stars) ? _tap.value : 0,
          colors: [AppColors.ratingStar, AppColors.accent],
        ),
        child: Center(
          child: Transform.scale(
            scale: 1 + 0.16 * _bump(_tap.value, 0),
            child: child,
          ),
        ),
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: 88,
        height: 88,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _moodColor.withValues(alpha: 0.16),
          shape: BoxShape.circle,
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          transitionBuilder: (child, animation) =>
              ScaleTransition(scale: animation, child: child),
          child: Text(
            _faces[_stars],
            key: ValueKey(_stars),
            style: const TextStyle(fontSize: 50, height: 1.15),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel() {
    return Container(
      key: ValueKey(_stars),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: _moodColor.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _labels[_stars - 1].tr,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: _moodColor,
          fontSize: FontSizes.text14,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildStar(int star) {
    final active = star <= _stars;
    final enter = CurvedAnimation(
      parent: _intro,
      curve: Interval((star - 1) * 0.13, 0.48 + (star - 1) * 0.13,
          curve: Curves.easeOutBack),
    );
    return Semantics(
      button: true,
      label: '$star',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _select(star),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: AnimatedBuilder(
            animation: Listenable.merge([_intro, _tap]),
            builder: (_, child) {
              final bump = active ? _bump(_tap.value, (star - 1) * 0.1) : 0.0;
              return Transform.scale(
                scale: enter.value * (1 + 0.3 * bump),
                child: Transform.rotate(angle: 0.25 * bump, child: child),
              );
            },
            child: Icon(
              active ? Icons.star_rounded : Icons.star_outline_rounded,
              size: 46,
              color: active ? AppColors.ratingStar : AppColors.secondaryText,
            ),
          ),
        ),
      ),
    );
  }
}

/// Small dots that fly away from the face on a high rating.
class _BurstPainter extends CustomPainter {
  const _BurstPainter({required this.progress, required this.colors});

  final double progress;
  final List<Color> colors;

  static const _dots = 12;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final center = size.center(Offset.zero);
    final distance = 44 + 36 * Curves.easeOut.transform(progress);
    for (var i = 0; i < _dots; i++) {
      final angle = i * 2 * math.pi / _dots;
      canvas.drawCircle(
        center + Offset(math.cos(angle), math.sin(angle)) * distance,
        (i.isEven ? 5 : 3.5) * (1 - progress),
        Paint()..color = colors[i % colors.length],
      );
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.progress != progress;
}
