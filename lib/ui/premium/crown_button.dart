import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_strings.dart';
import '../../controllers/premium/premium_controller.dart';
import '../../routes/app_routes.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';

/// Golden crown on the home screen. Opens the paywall; gone after buying.
class CrownButton extends StatelessWidget {
  const CrownButton({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<PremiumController>();
    return Obx(() {
      // Read first: Obx must always see it.
      final premium = controller.isPremium.value;
      if (premium || !controller.isSupported) return const SizedBox.shrink();
      return IconButton(
        tooltip: AppStrings.goPremium.tr,
        onPressed: () {
          // Fast taps must not open it, or be counted, twice.
          if (Get.currentRoute == AppRoutes.paywall) return;
          LogEventManager.logClick('home', 'crown');
          Get.toNamed(AppRoutes.paywall);
        },
        icon: const SizedBox(
          width: 26,
          height: 22,
          child: CustomPaint(painter: _CrownPainter()),
        ),
      );
    });
  }
}

class _CrownPainter extends CustomPainter {
  const _CrownPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..color = AppColors.articleAmber
      ..strokeWidth = w * 0.06
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.fill;
    final crown = Path()
      ..moveTo(w * 0.16, h * 0.74)
      ..lineTo(w * 0.09, h * 0.3)
      ..lineTo(w * 0.32, h * 0.5)
      ..lineTo(w * 0.5, h * 0.16)
      ..lineTo(w * 0.68, h * 0.5)
      ..lineTo(w * 0.91, h * 0.3)
      ..lineTo(w * 0.84, h * 0.74)
      ..close();
    canvas
      ..drawPath(crown, paint)
      // Again as a line, for round corners.
      ..drawPath(crown, Paint.from(paint)..style = PaintingStyle.stroke)
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(w * 0.15, h * 0.84, w * 0.85, h * 0.97),
          Radius.circular(h * 0.06),
        ),
        paint,
      );
    for (final (x, y) in const [(0.09, 0.24), (0.5, 0.11), (0.91, 0.24)]) {
      canvas.drawCircle(Offset(w * x, h * y), w * 0.075, paint);
    }
  }

  @override
  bool shouldRepaint(_CrownPainter oldDelegate) => false;
}
