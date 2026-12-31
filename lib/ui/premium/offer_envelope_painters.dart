import 'package:flutter/material.dart';

/// Half-transparent pocket that covers the lower part of the letter.
class EnvelopePocketPainter extends CustomPainter {
  EnvelopePocketPainter(Color Function(double) tint)
    : _edge = tint(0.4),
      _middle = tint(0.75);

  final Color _edge;
  final Color _middle;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a 370 x 120 grid.
    canvas.scale(size.width / 370, size.height / 120);
    final path = Path()
      ..moveTo(0, 1)
      ..lineTo(24, 1)
      ..cubicTo(78, 2, 136, 16, 185, 42)
      ..cubicTo(234, 16, 292, 2, 346, 1)
      ..lineTo(370, 1)
      ..lineTo(370, 120)
      ..lineTo(0, 120)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          colors: [
            _edge.withValues(alpha: 0.96),
            _middle.withValues(alpha: 0.6),
            _middle.withValues(alpha: 0.4),
            _middle.withValues(alpha: 0.6),
            _edge.withValues(alpha: 0.96),
          ],
          stops: const [0, 0.3, 0.5, 0.7, 1],
        ).createShader(const Rect.fromLTWH(0, 0, 370, 120)),
    );
  }

  @override
  bool shouldRepaint(EnvelopePocketPainter old) =>
      old._edge != _edge || old._middle != _middle;
}

/// Rounded peak on top of the front of the envelope.
class EnvelopePeakPainter extends CustomPainter {
  const EnvelopePeakPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a 370 x 50 grid; 51 hides the seam with the body below.
    canvas.scale(size.width / 370, size.height / 50);
    final path = Path()
      ..moveTo(0, 51)
      ..lineTo(0, 44)
      ..lineTo(166, 7)
      ..quadraticBezierTo(185, 2, 204, 7)
      ..lineTo(370, 44)
      ..lineTo(370, 51)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(EnvelopePeakPainter old) => old.color != color;
}
