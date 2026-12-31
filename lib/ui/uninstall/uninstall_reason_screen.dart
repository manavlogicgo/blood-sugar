import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_strings.dart';
import '../../constant/font_sizes.dart';
import '../../data/models/uninstall_reason.dart';
import '../../routes/app_routes.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../services/feedback_service.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_button.dart';
import '../../utils/common_textfield.dart';
import 'uninstall_widgets.dart';

/// Why the user uninstalls; saved in Firestore in English.
class UninstallReasonScreen extends StatefulWidget {
  const UninstallReasonScreen({super.key});

  @override
  State<UninstallReasonScreen> createState() => _UninstallReasonScreenState();
}

class _UninstallReasonScreenState extends State<UninstallReasonScreen>
    with ScreenAnalyticsMixin<UninstallReasonScreen> {
  final _note = TextEditingController();
  UninstallReason? _selected;
  bool _submitted = false;

  @override
  String get analyticsScreenName => AnalyticsScreen.uninstallReason;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  bool get _noteRequired => _selected == UninstallReason.other;

  bool get _canSubmit =>
      _selected != null && (!_noteRequired || _note.text.trim().isNotEmpty);

  void _select(UninstallReason reason) {
    LogEventManager.logClick(
      analyticsScreenName,
      'reason',
      {'reason': reason.id, 'index': UninstallReason.values.indexOf(reason)},
    );
    setState(() => _selected = reason);
  }

  void _submit() {
    final reason = _selected;
    if (reason == null || !_canSubmit || _submitted) return;
    _submitted = true;
    // The note goes to Firestore only.
    LogEventManager.logEvent('uninstall_reason_submit', {'reason': reason.id});
    // The next screen stays open long enough to send it.
    unawaited(
      FeedbackService.saveUninstallReason(reason, note: _note.text.trim()),
    );
    Get.offNamed(AppRoutes.uninstallThankYou);
  }

  @override
  Widget build(BuildContext context) {
    return UninstallScaffold(
      adLabel: ADLabelKey.uninstallReasonNative,
      onBackClick: logBackClick,
      footer: Column(
        children: [
          CommonButton(
            text: AppStrings.submitUninstall.tr,
            enabled: _canSubmit,
            onTap: _submit,
          ),
          UninstallTextButton(
            text: AppStrings.backToHome.tr,
            onTap: () {
              LogEventManager.logClick(analyticsScreenName, 'back_to_home');
              goHome();
            },
          ),
        ],
      ),
      children: [
        Text(
          AppStrings.uninstallReasonTitle.tr,
          style: TextStyle(
            color: AppColors.primaryText,
            fontSize: FontSizes.text22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          AppStrings.uninstallReasonDesc.tr,
          style: TextStyle(
            color: AppColors.secondaryText,
            fontSize: FontSizes.text14,
          ),
        ),
        const SizedBox(height: 14),
        for (final reason in UninstallReason.values)
          _ReasonTile(
            reason: reason,
            selected: reason == _selected,
            onTap: () => _select(reason),
          ),
        const SizedBox(height: 4),
        CommonTextField(
          controller: _note,
          hintText: _noteRequired
              ? AppStrings.noteRequired.tr
              : AppStrings.noteOptional.tr,
          maxLines: 3,
          maxLength: 300,
          onChanged: (_) => setState(() {}),
        ),
      ],
    );
  }
}

class _ReasonTile extends StatelessWidget {
  const _ReasonTile({
    required this.reason,
    required this.selected,
    required this.onTap,
  });

  final UninstallReason reason;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.accent : AppColors.secondaryText;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        selected: selected,
        button: true,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: selected
                  ? AppColors.cardSurfaceElevated
                  : AppColors.cardSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? AppColors.accent : AppColors.dividerColor,
                width: 1.4,
              ),
            ),
            child: Row(
              children: [
                Icon(reason.icon, color: color, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    reason.textKey.tr,
                    style: TextStyle(
                      color: AppColors.primaryText,
                      fontSize: FontSizes.text15,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: color,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
