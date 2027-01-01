import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../constant/app_strings.dart';
import '../constant/font_sizes.dart';
import '../services/ad_service/ad_label_key.dart';
import '../services/ad_service/dynamic_ad_widget.dart';
import '../services/log_event_manager.dart';
import '../theme/app_colors.dart';
import 'app_sheet.dart';
import 'common_button.dart';

/// Yes/no question in a bottom sheet. Resolves to true only
/// when the confirm button is tapped.
///
/// [name] starts the events: `exit_sheet_show`, `exit_sheet_confirm_click`,
/// `exit_sheet_cancel_click` and `exit_sheet_close` (tapped outside or back).
Future<bool> showConfirmSheet({
  required BuildContext context,
  required String name,
  required IconData icon,
  required String title,
  required String message,
  required String confirmText,
  String? detail,
  bool isDestructive = false,
  String? adLabel,
}) async {
  LogEventManager.logSheetShow(name);
  final confirmed = await showAppSheet<bool>(
    context: context,
    builder: (_) => _ConfirmSheet(
      icon: icon,
      title: title,
      message: message,
      confirmText: confirmText,
      detail: detail,
      isDestructive: isDestructive,
      adLabel: adLabel,
    ),
  );
  switch (confirmed) {
    case true:
      LogEventManager.logClick(name, 'confirm');
    case false:
      LogEventManager.logClick(name, 'cancel');
    case null:
      LogEventManager.logEvent('${name}_close');
  }
  return confirmed ?? false;
}

class _ConfirmSheet extends StatelessWidget {
  const _ConfirmSheet({
    required this.icon,
    required this.title,
    required this.message,
    required this.confirmText,
    required this.detail,
    required this.isDestructive,
    required this.adLabel,
  });

  final IconData icon;
  final String title;
  final String message;
  final String confirmText;

  /// What the question is about, e.g. the record being deleted.
  final String? detail;
  final bool isDestructive;
  final String? adLabel;

  @override
  Widget build(BuildContext context) {
    final color = isDestructive ? AppColors.danger : AppColors.accent;
    return AppSheet(
      color: AppColors.cardSurface,
      footer: switch (adLabel) {
        final label? => DynamicAdWidget(
          adLabel: label,
          position: AdPosition.bottom,
          padding: DynamicAdWidget.atEdge,
          spaceWithout: 20,
        ),
        null => null,
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 30),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.primaryText,
              fontSize: FontSizes.text20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.secondaryText,
              fontSize: FontSizes.text14,
              height: 1.45,
            ),
          ),
          if (detail != null) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              decoration: BoxDecoration(
                color: AppColors.cardSurfaceElevated,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                detail!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.primaryText,
                  fontSize: FontSizes.text14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: CommonButton(
                  text: AppStrings.cancel.tr,
                  backgroundColor: AppColors.cardSurfaceElevated,
                  textColor: AppColors.primaryText,
                  borderRadius: 14,
                  onTap: () => Navigator.of(context).pop(false),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: CommonButton(
                  text: confirmText,
                  backgroundColor: isDestructive
                      ? AppColors.danger
                      : AppColors.accentFill,
                  textColor: isDestructive
                      ? AppColors.onDanger
                      : AppColors.onAccent,
                  borderRadius: 14,
                  onTap: () => Navigator.of(context).pop(true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
