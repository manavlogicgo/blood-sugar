import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../constant/app_strings.dart';
import '../constant/font_sizes.dart';
import '../services/log_event_manager.dart';
import '../services/rate_us_service.dart';
import '../theme/app_colors.dart';
import 'common_button.dart';

/// Rate Us Bottom Sheet matching the reference screenshot:
/// - Floating emoji overlapping top-left (no circle background)
/// - Left-aligned title & subtitle
/// - 5 evenly spaced stars (5th star outlined in mint)
/// - "The best we can get" + smooth curved mint arrow pointing up to the 5th star
Future<void> showRateUsSheet(BuildContext context) {
  LogEventManager.logRateUsSheetShow();
  return showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.transparent,
    isScrollControlled: true,
    builder: (_) => const _RateUsSheetContent(),
  );
}

class _RateUsSheetContent extends StatefulWidget {
  const _RateUsSheetContent();

  @override
  State<_RateUsSheetContent> createState() => _RateUsSheetContentState();
}

class _RateUsSheetContentState extends State<_RateUsSheetContent> {
  int _selectedStars = 0;

  String get _emoji {
    if (_selectedStars == 0) return '😃';
    if (_selectedStars <= 2) return '😕';
    if (_selectedStars == 3) return '🙂';
    if (_selectedStars == 4) return '😄';
    return '😍';
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 34),
          padding: const EdgeInsets.fromLTRB(22, 52, 22, 24),
          decoration: const BoxDecoration(
            color: AppColors.cardSurfaceElevated,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.rateTitle.tr,
                  style: TextStyle(
                    color: AppColors.whiteText,
                    fontSize: FontSizes.text22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  AppStrings.rateSubtitle.tr,
                  style: TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: FontSizes.text14,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 22),

                // 5 evenly spaced stars
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(5, (index) {
                    final star = index + 1;
                    final active = star <= _selectedStars;
                    final isFifth = star == 5;
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        setState(() => _selectedStars = star);
                        LogEventManager.logRateUsStarSelect(star);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 4,
                        ),
                        child: Icon(
                          active
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 46,
                          color: active
                              ? AppColors.yellowCard
                              : (isFifth
                                  ? AppColors.accentMint
                                  : AppColors.secondaryText),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 2),

                // "The best we can get" + smooth curved arrow — hidden on 4 or 5 stars
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeInOut,
                  child: _selectedStars < 4
                      ? Padding(
                          padding: const EdgeInsets.only(right: 16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(bottom: 1),
                                child: Text(
                                  AppStrings.rateBestHint.tr,
                                  style: TextStyle(
                                    color: AppColors.whiteText
                                        .withValues(alpha: 0.9),
                                    fontSize: FontSizes.text13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                width: 28,
                                height: 22,
                                child: CustomPaint(
                                  painter: _CurvedArrowPainter(
                                    color: AppColors.accentMint,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      : const SizedBox(width: double.infinity, height: 10),
                ),
                const SizedBox(height: 20),

                CommonButton(
                  text: AppStrings.rateButton.tr,
                  enabled: _selectedStars > 0,
                  backgroundColor: AppColors.accentMint,
                  height: 50,
                  borderRadius: 14,
                  onTap: () async {
                    LogEventManager.logRateUsSubmit(_selectedStars);
                    Navigator.of(context).pop();
                    await RateUsService.requestReview();
                  },
                ),
              ],
            ),
          ),
        ),

        // Floating emoji overlapping the top-left corner cleanly (no circle wrapper)
        Positioned(
          top: 0,
          left: 22,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: Text(
              _emoji,
              key: ValueKey(_emoji),
              style: const TextStyle(fontSize: 64, height: 1.0),
            ),
          ),
        ),
      ],
    );
  }
}

class _CurvedArrowPainter extends CustomPainter {
  const _CurvedArrowPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(0, size.height - 3)
      ..quadraticBezierTo(
        size.width * 0.62,
        size.height - 1,
        size.width - 3,
        3,
      );
    canvas.drawPath(path, paint);

    // Arrowhead pointing up-right toward the 5th star
    final head = Path()
      ..moveTo(size.width - 10, 4)
      ..lineTo(size.width - 3, 3)
      ..lineTo(size.width - 2, 10);
    canvas.drawPath(head, paint);
  }

  @override
  bool shouldRepaint(covariant _CurvedArrowPainter oldDelegate) =>
      oldDelegate.color != color;
}
