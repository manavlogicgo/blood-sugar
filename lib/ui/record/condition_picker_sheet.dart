import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_strings.dart';
import '../../constant/font_sizes.dart';
import '../../controllers/tracker/tracker_controller.dart';
import '../../data/models/blood_sugar_record_model.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_button.dart';

/// Condition picker sheet:
/// - When `includeAll == true` (filter mode in Tracker/History): shows a clean list
///   with each condition's **record count pill on the right** and no empty top gap.
/// - When `includeAll == false` (Add/Edit record): shows the flat straight snapping picker.
Future<void> showConditionPickerSheet({
  required BuildContext context,
  required SugarCondition? selected,
  bool includeAll = false,
  required ValueChanged<SugarCondition?> onSelect,
}) {
  final options = <SugarCondition?>[
    if (includeAll) null,
    ...SugarCondition.values,
  ];
  final initialIndex = options.indexOf(selected).clamp(0, options.length - 1);

  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => includeAll
        ? _ConditionFilterListSheet(
            options: options,
            initialSelected: selected,
            onSave: (value) {
              Navigator.of(ctx).pop();
              onSelect(value);
            },
          )
        : _ConditionPickerDialog(
            options: options,
            initialIndex: initialIndex,
            onSave: (value) {
              Navigator.of(ctx).pop();
              onSelect(value);
            },
          ),
  );
}

/// Filter sheet showing condition name (left) + live record count pill (right).
class _ConditionFilterListSheet extends StatefulWidget {
  const _ConditionFilterListSheet({
    required this.options,
    required this.initialSelected,
    required this.onSave,
  });

  final List<SugarCondition?> options;
  final SugarCondition? initialSelected;
  final ValueChanged<SugarCondition?> onSave;

  @override
  State<_ConditionFilterListSheet> createState() =>
      _ConditionFilterListSheetState();
}

class _ConditionFilterListSheetState extends State<_ConditionFilterListSheet> {
  late SugarCondition? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialSelected;
  }

  int _countFor(SugarCondition? cond, List<BloodSugarRecordModel> records) {
    if (cond == null) return records.length;
    return records.where((r) => r.condition == cond).length;
  }

  @override
  Widget build(BuildContext context) {
    final records = Get.isRegistered<TrackerController>()
        ? Get.find<TrackerController>().records
        : const <BloodSugarRecordModel>[];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          decoration: BoxDecoration(
            color: AppColors.cardSurfaceElevated,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppStrings.condition.tr,
                    style: TextStyle(
                      color: AppColors.whiteText,
                      fontSize: FontSizes.text19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: AppColors.secondaryText.withValues(alpha: 0.72),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        color: AppColors.cardSurfaceElevated,
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Condition rows with count badge on the right
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 340),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: widget.options.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final cond = widget.options[index];
                    final isSelected = cond == _selected;
                    final count = _countFor(cond, records);
                    final hasData = count > 0;
                    final label = cond == null
                        ? AppStrings.allConditions.tr
                        : cond.labelKey.tr;

                    return Material(
                      color: isSelected
                          ? AppColors.accentMint.withValues(alpha: 0.16)
                          : AppColors.cardSurface,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => setState(() => _selected = cond),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.accentMint
                                  : Colors.transparent,
                              width: 1.2,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                isSelected
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                size: 19,
                                color: isSelected
                                    ? AppColors.accentMint
                                    : AppColors.secondaryText
                                        .withValues(alpha: 0.55),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  label,
                                  style: TextStyle(
                                    color: isSelected
                                        ? AppColors.whiteText
                                        : (hasData
                                            ? AppColors.whiteText
                                                .withValues(alpha: 0.9)
                                            : AppColors.secondaryText
                                                .withValues(alpha: 0.65)),
                                    fontSize: FontSizes.text15,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColors.accentMint
                                      : (hasData
                                          ? AppColors.dividerColor
                                              .withValues(alpha: 0.8)
                                          : AppColors.deepSurface
                                              .withValues(alpha: 0.5)),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '$count',
                                  style: TextStyle(
                                    color: isSelected
                                        ? AppColors.whiteText
                                        : (hasData
                                            ? AppColors.whiteText
                                            : AppColors.secondaryText
                                                .withValues(alpha: 0.6)),
                                    fontSize: FontSizes.text12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),

              CommonButton(
                text: AppStrings.save.tr,
                backgroundColor: AppColors.accentMint,
                height: 50,
                borderRadius: 14,
                onTap: () => widget.onSave(_selected),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Flat straight vertical snapping picker used when choosing a condition in Add/Edit Record.
class _ConditionPickerDialog extends StatefulWidget {
  const _ConditionPickerDialog({
    required this.options,
    required this.initialIndex,
    required this.onSave,
  });

  final List<SugarCondition?> options;
  final int initialIndex;
  final ValueChanged<SugarCondition?> onSave;

  @override
  State<_ConditionPickerDialog> createState() => _ConditionPickerDialogState();
}

class _ConditionPickerDialogState extends State<_ConditionPickerDialog> {
  static const double _itemExtent = 46;
  late int _currentIndex;
  late final FixedExtentScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _scrollController = FixedExtentScrollController(
      initialItem: widget.initialIndex,
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          decoration: BoxDecoration(
            color: AppColors.cardSurfaceElevated,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppStrings.condition.tr,
                    style: TextStyle(
                      color: AppColors.whiteText,
                      fontSize: FontSizes.text19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: AppColors.secondaryText.withValues(alpha: 0.72),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        color: AppColors.cardSurfaceElevated,
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Flat straight vertical snapping picker with center divider lines
              SizedBox(
                height: _itemExtent * 5,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    IgnorePointer(
                      child: SizedBox(
                        width: 150,
                        height: _itemExtent,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              height: 1,
                              color: AppColors.secondaryText
                                  .withValues(alpha: 0.45),
                            ),
                            Container(
                              height: 1,
                              color: AppColors.secondaryText
                                  .withValues(alpha: 0.45),
                            ),
                          ],
                        ),
                      ),
                    ),
                    ListWheelScrollView.useDelegate(
                      controller: _scrollController,
                      itemExtent: _itemExtent,
                      physics: const FixedExtentScrollPhysics(),
                      diameterRatio: 100.0,
                      perspective: 0.00001,
                      useMagnifier: false,
                      overAndUnderCenterOpacity: 1.0,
                      onSelectedItemChanged: (idx) {
                        setState(() => _currentIndex = idx);
                      },
                      childDelegate: ListWheelChildBuilderDelegate(
                        childCount: widget.options.length,
                        builder: (context, index) {
                          final cond = widget.options[index];
                          final label = cond == null
                              ? AppStrings.allConditions.tr
                              : cond.labelKey.tr;
                          final distance = (index - _currentIndex).abs();
                          final isSelected = distance == 0;
                          final opacity = distance == 0
                              ? 1.0
                              : (distance == 1 ? 0.65 : 0.42);
                          return GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              _scrollController.animateToItem(
                                index,
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOut,
                              );
                            },
                            child: Center(
                              child: Text(
                                label,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: (isSelected
                                          ? AppColors.whiteText
                                          : AppColors.secondaryText)
                                      .withValues(alpha: opacity),
                                  fontSize: FontSizes.text17,
                                  fontWeight: isSelected
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              CommonButton(
                text: AppStrings.save.tr,
                backgroundColor: AppColors.accentMint,
                height: 50,
                borderRadius: 14,
                onTap: () => widget.onSave(widget.options[_currentIndex]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
