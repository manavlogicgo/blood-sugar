import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// Award rosette with ribbons, such as "40% OFF". Drawn, not a picture, so
/// that the saving and the language can change.
class OfferRosetteBadge extends StatelessWidget {
  const OfferRosetteBadge({super.key, required this.text, required this.width});

  /// Two words go on two lines.
  final String text;
  final double width;

  static const _heightFactor = 1.2;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: width * _heightFactor,
      child: CustomPaint(
        painter: _RosettePainter(AppColors.premiumGradient),
        child: Align(
          alignment: Alignment.topCenter,
          child: SizedBox.square(
            dimension: width,
            child: Center(
              child: Transform.rotate(
                angle: -0.1,
                child: SizedBox(
                  width: width * 0.62,
                  height: width * 0.5,
                  child: FittedBox(
                    child: Text(
                      text.replaceFirst(' ', '\n'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.whiteColor,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        height: 1.1,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RosettePainter extends CustomPainter {
  const _RosettePainter(this.gradient);

  final Gradient gradient;

  static const _gold = [
    Color(0xFFFFE58A),
    Color(0xFFF5B301),
    Color(0xFFFFF0B3),
    Color(0xFFD98E04),
  ];

  /// A flower with round petals.
  static Path _flower(Offset center, double radius) {
    const petals = 10;
    const steps = petals * 16;
    return Path()
      ..addPolygon([
        for (var i = 0; i < steps; i++)
          center +
              Offset.fromDirection(
                i * 2 * math.pi / steps,
                radius *
                    (0.88 + 0.12 * math.sin(i * math.pi * petals / steps).abs()),
              ),
      ], true);
  }

  /// One ribbon that hangs from the origin, with a notch at its end.
  static Path _ribbon(double width, double length) => Path()
    ..moveTo(-width / 2, 0)
    ..lineTo(width / 2, 0)
    ..lineTo(width / 2, length)
    ..lineTo(0, length - width * 0.4)
    ..lineTo(-width / 2, length)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final center = Offset(w / 2, w / 2);
    final all = Offset.zero & size;
    final gold = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: _gold,
      ).createShader(all);
    final fill = Paint()..shader = gradient.createShader(all);

    for (final side in const [-1.0, 1.0]) {
      canvas
        ..save()
        ..translate(w * (0.5 + side * 0.12), w * 0.6)
        ..rotate(-side * 0.42)
        ..drawPath(_ribbon(w * 0.26, w * 0.58), gold)
        ..drawPath(_ribbon(w * 0.18, w * 0.54), fill)
        ..restore();
    }

    final edge = _flower(center, w * 0.49);
    canvas
      ..drawShadow(edge, const Color(0xFF000000), 3, true)
      ..drawPath(edge, gold)
      ..drawPath(_flower(center, w * 0.435), fill)
      ..drawPath(
        _flower(center, w * 0.385),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.012
          ..color = AppColors.whiteColor.withValues(alpha: 0.35),
      );
  }

  @override
  bool shouldRepaint(_RosettePainter old) => old.gradient != gradient;
}
