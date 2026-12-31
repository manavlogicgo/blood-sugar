import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_strings.dart';
import '../../constant/font_sizes.dart';
import '../../controllers/premium/premium_controller.dart';
import '../../routes/app_routes.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';

/// Polished Go Premium banner at the top of Settings. Opens the paywall.
class PremiumCard extends StatelessWidget {
  const PremiumCard({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<PremiumController>();
    if (!controller.isSupported) return const SizedBox.shrink();
    final radius = BorderRadius.circular(20);

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: AppColors.accent.withValues(alpha: 0.28),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: BoxDecoration(gradient: AppColors.premiumGradient),
            child: InkWell(
              onTap: () {
                LogEventManager.logClick('settings', 'premium');
                Get.toNamed(AppRoutes.paywall);
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 15, 14, 15),
                child: Row(
                  children: [
                    // Glossy blood drop + crown badge
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppColors.onAccent.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.onAccent.withValues(alpha: 0.35),
                          width: 1.2,
                        ),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Icon(
                            Icons.water_drop_rounded,
                            color: AppColors.onAccent,
                            size: 28,
                          ),
                          Positioned(
                            top: 6,
                            right: 6,
                            child: Container(
                              width: 15,
                              height: 15,
                              decoration: const BoxDecoration(
                                color: AppColors.articleAmber,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.workspace_premium_rounded,
                                color: AppColors.darkText,
                                size: 10,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),

                    // Title & subtitle
                    Expanded(
                      child: Obx(() {
                        final premium = controller.isPremium.value;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              premium
                                  ? AppStrings.premiumActive.tr
                                  : AppStrings.goPremium.tr,
                              style: TextStyle(
                                color: AppColors.onAccent,
                                fontSize: FontSizes.text17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              premium
                                  ? AppStrings.premiumActiveDesc.tr
                                  : AppStrings.premiumCardDesc.tr,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppColors.onAccent.withValues(
                                  alpha: 0.9,
                                ),
                                fontSize: FontSizes.text12,
                                height: 1.25,
                              ),
                            ),
                          ],
                        );
                      }),
                    ),
                    const SizedBox(width: 8),

                    // Sleek amber PRO pill CTA
                    Obx(() {
                      final premium = controller.isPremium.value;
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: premium
                              ? AppColors.onAccent.withValues(alpha: 0.2)
                              : AppColors.articleAmber,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'PRO',
                              style: TextStyle(
                                color: premium
                                    ? AppColors.onAccent
                                    : AppColors.darkText,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(width: 2),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: premium
                                  ? AppColors.onAccent
                                  : AppColors.darkText,
                              size: 16,
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
