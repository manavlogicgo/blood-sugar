import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_constant.dart';
import '../../constant/app_strings.dart';
import '../../constant/font_sizes.dart';
import '../../controllers/target_range/target_range_controller.dart';
import '../../controllers/tracker/tracker_controller.dart';
import '../../data/models/blood_sugar_record_model.dart';
import '../../data/models/target_range_model.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/dynamic_ad_widget.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_sheet.dart';
import '../../utils/common_appbar.dart';
import '../../utils/common_button.dart';
import '../../utils/common_switch.dart';

class EditTargetRangeScreen extends StatefulWidget {
  const EditTargetRangeScreen({super.key});

  @override
  State<EditTargetRangeScreen> createState() => _EditTargetRangeScreenState();
}

class _EditTargetRangeScreenState extends State<EditTargetRangeScreen>
    with ScreenAnalyticsMixin<EditTargetRangeScreen> {
  final rangeController = Get.find<TargetRangeController>();
  final tracker = Get.find<TrackerController>();

  @override
  String get analyticsScreenName => AnalyticsScreen.editTargetRange;

  void _showInfoDialog() {
    LogEventManager.logClick(analyticsScreenName, 'info');
    Get.generalDialog<void>(
      barrierDismissible: true,
      barrierLabel: AppStrings.close.tr,
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, _, _) => const _RangeInfoBox(),
      transitionBuilder: (_, animation, _, child) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, -0.05), end: Offset.zero)
              .animate(animation),
          child: child,
        ),
      ),
    );
  }

  Future<void> _showEditRangeDialog(TargetRangeModel model, String unit) async {
    LogEventManager.logClick(analyticsScreenName, 'edit');
    LogEventManager.logSheetShow('range_sheet');
    await showAppSheet(
      context: context,
      builder: (ctx) => _EditRangeSheet(
        model: model,
        unit: unit,
        onSave: (low, normal, pre) async {
          await rangeController.updateThresholds(
            condition: model.condition,
            lowMaxMgDl: low,
            normalMaxMgDl: normal,
            preDiabetesMaxMgDl: pre,
          );
        },
      ),
    );
  }

  Widget _buildCondition(SugarCondition cond, String unit) {
    final model =
        rangeController.ranges[cond] ?? TargetRangeModel.defaults()[cond]!;
    return _RangeConditionCard(
      title: cond.labelKey.tr,
      model: model,
      unit: unit,
      showToggle: true,
      expanded: model.enabled,
      onEdit: () => _showEditRangeDialog(model, unit),
      onToggle: (val) => rangeController.toggleCondition(cond, val),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final unit = tracker.unit.value;
      final defaultRange =
          rangeController.ranges[SugarCondition.defaultCondition] ??
              TargetRangeModel.defaults()[SugarCondition.defaultCondition]!;
      final specifiedConditions = SugarCondition.values
          .where((c) => c != SugarCondition.defaultCondition)
          .toList();

      return Scaffold(
        backgroundColor: AppColors.appBackground,
        appBar: CommonAppBar(
          title: AppStrings.editTargetRange.tr,
          subtitle: AppStrings.unitLabel.trParams({'unit': unit}),
          onBack: goBack,
          backAdKey: backAdKey,
          actions: [
            IconButton(
              onPressed: _showInfoDialog,
              icon: Icon(
                Icons.help_outline_rounded,
                color: AppColors.primaryText,
              ),
            ),
          ],
        ),
        // Not a ListView: that would load the ad again after scrolling.
        body: SingleChildScrollView(
          padding: const EdgeInsets.only(top: 8, bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: DynamicAdWidget.withSideSpace([
              const DynamicAdWidget(
                adLabel: ADLabelKey.targetRangeBottomAd,
                position: AdPosition.top,
                padding: DynamicAdWidget.between,
              ),
              // Default card
              _RangeConditionCard(
                title: AppStrings.condDefault.tr,
                subtitle: AppStrings.forUnspecified.tr,
                model: defaultRange,
                unit: unit,
                showToggle: false,
                expanded: true,
                onEdit: () => _showEditRangeDialog(defaultRange, unit),
                onToggle: (_) {},
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 10),
                child: Text(
                  AppStrings.specified.tr,
                  style: TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: FontSizes.text13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              for (final cond in specifiedConditions) ...[
                _buildCondition(cond, unit),
                if (cond == SugarCondition.beforeMeal)
                  const DynamicAdWidget(
                    adLabel: ADLabelKey.targetRangeBottomAd,
                    position: AdPosition.middle,
                    padding: DynamicAdWidget.between,
                    spaceWithout: 12,
                  )
                else if (cond != specifiedConditions.last)
                  const SizedBox(height: 12),
              ],
              const DynamicAdWidget(
                adLabel: ADLabelKey.targetRangeBottomAd,
                position: AdPosition.bottom,
                padding: DynamicAdWidget.between,
                spaceWithout: 12,
              ),
            ]),
          ),
        ),
      );
    });
  }
}

/// Help of the "?" button, right below the app bar and as wide as the cards.
class _RangeInfoBox extends StatelessWidget {
  const _RangeInfoBox();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, kToolbarHeight + 12, 16, 16),
        child: Material(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 8, 2),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 17,
                        backgroundColor: AppColors.accentFill,
                        child: Icon(
                          Icons.medical_information_rounded,
                          color: AppColors.onAccent,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          AppStrings.targetRangeInfo.tr,
                          style: TextStyle(
                            color: AppColors.primaryText,
                            fontSize: FontSizes.text13,
                            height: 1.4,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      child: Text(
                        AppStrings.gotIt.tr,
                        style: TextStyle(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RangeConditionCard extends StatelessWidget {
  const _RangeConditionCard({
    required this.title,
    this.subtitle,
    required this.model,
    required this.unit,
    required this.showToggle,
    required this.expanded,
    required this.onEdit,
    required this.onToggle,
  });

  final String title;
  final String? subtitle;
  final TargetRangeModel model;
  final String unit;
  final bool showToggle;
  final bool expanded;
  final VoidCallback onEdit;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: AppTheme.card(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: expanded ? onEdit : null,
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: TextStyle(
                            color: AppColors.primaryText,
                            fontSize: FontSizes.text16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (expanded) ...[
                        const SizedBox(width: 6),
                        Icon(
                          Icons.edit_rounded,
                          size: 15,
                          color: AppColors.secondaryText,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (showToggle)
                CommonSwitch(value: expanded, onChanged: onToggle),
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 3),
            Text(
              subtitle!,
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: FontSizes.text12,
              ),
            ),
          ],
          if (expanded) ...[
            const SizedBox(height: 12),
            _RangeRow(
              color: AppColors.statusLow,
              label: AppStrings.statusLow.tr,
              value: model.lowLabel(unit),
            ),
            const SizedBox(height: 6),
            _RangeRow(
              color: AppColors.statusNormal,
              label: AppStrings.statusNormal.tr,
              value: model.normalLabel(unit),
            ),
            const SizedBox(height: 6),
            _RangeRow(
              color: AppColors.statusPreDiabetes,
              label: AppStrings.statusPreDiabetes.tr,
              value: model.preDiabetesLabel(unit),
            ),
            const SizedBox(height: 6),
            _RangeRow(
              color: AppColors.statusDiabetes,
              label: AppStrings.statusDiabetes.tr,
              value: model.diabetesLabel(unit),
            ),
          ],
        ],
      ),
    );
  }
}

class _RangeRow extends StatelessWidget {
  const _RangeRow({
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: AppColors.secondaryText,
              fontSize: FontSizes.text13,
            ),
          ),
        ),
        Text(
          value,
          // Keeps "< 72" from turning into "72 >" in Arabic.
          textDirection: TextDirection.ltr,
          style: TextStyle(
            color: AppColors.primaryText,
            fontSize: FontSizes.text13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _EditRangeSheet extends StatefulWidget {
  const _EditRangeSheet({
    required this.model,
    required this.unit,
    required this.onSave,
  });

  final TargetRangeModel model;
  final String unit;
  final Future<void> Function(double low, double normal, double pre) onSave;

  @override
  State<_EditRangeSheet> createState() => _EditRangeSheetState();
}

class _EditRangeSheetState extends State<_EditRangeSheet> {
  late final TextEditingController _lowCtrl;
  late final TextEditingController _normalCtrl;
  late final TextEditingController _preCtrl;

  double _toUnit(double mgDl) => widget.unit == AppConstant.unitMmol
      ? mgDl / AppConstant.mmolToMgDlFactor
      : mgDl;

  double _toMgDl(double val) => widget.unit == AppConstant.unitMmol
      ? val * AppConstant.mmolToMgDlFactor
      : val;

  String _fmt(double mgDl) =>
      _toUnit(mgDl).toStringAsFixed(widget.unit == AppConstant.unitMmol ? 1 : 0);

  @override
  void initState() {
    super.initState();
    _lowCtrl = TextEditingController(text: _fmt(widget.model.lowMaxMgDl));
    _normalCtrl = TextEditingController(text: _fmt(widget.model.normalMaxMgDl));
    _preCtrl =
        TextEditingController(text: _fmt(widget.model.preDiabetesMaxMgDl));
  }

  @override
  void dispose() {
    _lowCtrl.dispose();
    _normalCtrl.dispose();
    _preCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lowText = _lowCtrl.text.trim();
    final normalText = _normalCtrl.text.trim();
    final preText = _preCtrl.text.trim();

    return AppSheet(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.model.condition.labelKey.tr,
                      style: TextStyle(
                        color: AppColors.primaryText,
                        fontSize: FontSizes.text19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppStrings.unitLabel.trParams({'unit': widget.unit}),
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: FontSizes.text12,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () {
                  LogEventManager.logClick('range_sheet', 'close');
                  Navigator.of(context).pop();
                },
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: AppColors.secondaryText.withValues(alpha: 0.72),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.close_rounded,
                    color: AppColors.cardSurfaceElevated,
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _EditRangeRow(
            color: AppColors.statusLow,
            label: AppStrings.statusLow.tr,
            prefix: '<',
            trailingWidget: _RangePillInput(
              controller: _lowCtrl,
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(height: 12),
          _EditRangeRow(
            color: AppColors.statusNormal,
            label: AppStrings.statusNormal.tr,
            prefix: '$lowText   ~',
            trailingWidget: _RangePillInput(
              controller: _normalCtrl,
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(height: 12),
          _EditRangeRow(
            color: AppColors.statusPreDiabetes,
            label: AppStrings.statusPreDiabetes.tr,
            prefix: '$normalText   ~',
            trailingWidget: SizedBox(
              width: 66,
              child: Center(
                child: Text(
                  preText,
                  style: TextStyle(
                    color: AppColors.primaryText,
                    fontSize: FontSizes.text15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _EditRangeRow(
            color: AppColors.statusDiabetes,
            label: AppStrings.statusDiabetes.tr,
            prefix: '≥',
            trailingWidget: _RangePillInput(
              controller: _preCtrl,
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(height: 22),
          CommonButton(
            text: AppStrings.save.tr,
            backgroundColor: AppColors.accentFill,
            height: 50,
            borderRadius: 14,
            onTap: () async {
              final low = _toMgDl(
                double.tryParse(_lowCtrl.text) ??
                    _toUnit(widget.model.lowMaxMgDl),
              );
              final normal = _toMgDl(
                double.tryParse(_normalCtrl.text) ??
                    _toUnit(widget.model.normalMaxMgDl),
              );
              final pre = _toMgDl(
                double.tryParse(_preCtrl.text) ??
                    _toUnit(widget.model.preDiabetesMaxMgDl),
              );
              final valid = low < normal && normal < pre;
              LogEventManager.logClick('range_sheet', 'save', {
                'valid': valid,
              });
              if (valid) {
                await widget.onSave(low, normal, pre);
              }
              if (context.mounted) Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }
}

class _EditRangeRow extends StatelessWidget {
  const _EditRangeRow({
    required this.color,
    required this.label,
    required this.prefix,
    required this.trailingWidget,
  });

  final Color color;
  final String label;
  final String prefix;
  final Widget trailingWidget;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: AppColors.primaryText,
              fontSize: FontSizes.text15,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          textDirection: TextDirection.ltr,
          children: [
            Text(
              prefix,
              textDirection: TextDirection.ltr,
              style: TextStyle(
                color: AppColors.primaryText,
                fontSize: FontSizes.text15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 12),
            trailingWidget,
          ],
        ),
      ],
    );
  }
}

class _RangePillInput extends StatelessWidget {
  const _RangePillInput({
    required this.controller,
    required this.onChanged,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 66,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.dividerColor.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        textAlign: TextAlign.center,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: TextStyle(
          color: AppColors.primaryText,
          fontSize: FontSizes.text15,
          fontWeight: FontWeight.w800,
        ),
        decoration: const InputDecoration(
          border: InputBorder.none,
          isDense: true,
          contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        ),
      ),
    );
  }
}
