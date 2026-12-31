import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../constant/app_strings.dart';
import '../constant/font_sizes.dart';
import '../controllers/theme/theme_controller.dart';
import '../theme/app_colors.dart';
import 'common_switch.dart';

/// Row with the dark mode switch, shared by onboarding and settings.
class DarkModeTile extends StatelessWidget {
  const DarkModeTile({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ThemeController>();
    return Obx(() {
      final dark = controller.isDark.value;
      return InkWell(
        onTap: () => controller.setDark(!dark),
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(
                dark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                color: AppColors.primaryText,
                size: 22,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  AppStrings.darkMode.tr,
                  style: TextStyle(
                    color: AppColors.primaryText,
                    fontSize: FontSizes.text15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              CommonSwitch(value: dark, onChanged: controller.setDark),
            ],
          ),
        ),
      );
    });
  }
}
