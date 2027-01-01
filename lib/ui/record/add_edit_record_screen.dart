import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_constant.dart';
import '../../constant/app_strings.dart';
import '../../constant/font_sizes.dart';
import '../../controllers/target_range/target_range_controller.dart';
import '../../controllers/tracker/tracker_controller.dart';
import '../../data/models/blood_sugar_record_model.dart';
import '../../routes/app_routes.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/ad_service/back_ad_pop_scope.dart';
import '../../services/ad_service/dynamic_ad_widget.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_toast.dart';
import '../../utils/common_button.dart';
import '../../utils/common_textfield.dart';
import '../../utils/confirm_sheet.dart';
import '../../utils/rate_us_prompt.dart';
import '../../utils/unsaved_input.dart';
import 'condition_picker_sheet.dart';
import 'notes_tag_sheet.dart';
import '../../utils/app_date.dart';

class AddEditRecordScreen extends StatefulWidget {
  const AddEditRecordScreen({super.key});

  @override
  State<AddEditRecordScreen> createState() => _AddEditRecordScreenState();
}

class _AddEditRecordScreenState extends State<AddEditRecordScreen>
    with
        ScreenAnalyticsMixin<AddEditRecordScreen>,
        UnsavedInput<AddEditRecordScreen> {
  final tracker = Get.find<TrackerController>();
  final rangeController = Get.find<TargetRangeController>();

  BloodSugarRecordModel? _editing;
  late String _unit;
  late SugarCondition _condition;
  late DateTime _dateTime;
  late final TextEditingController _valueController;
  late final TextEditingController _noteController;
  bool _showNoteSection = false;
  bool _showDescriptionField = false;
  List<String> _selectedTags = [];

  @override
  String get analyticsScreenName =>
      _editing == null ? AnalyticsScreen.addRecord : AnalyticsScreen.editRecord;

  @override
  void initState() {
    final arg = Get.arguments;
    if (arg is BloodSugarRecordModel) {
      _editing = arg;
    }
    _unit = tracker.unit.value;
    _condition = _editing?.condition ?? SugarCondition.defaultCondition;
    _dateTime = _editing?.dateTime ?? DateTime.now();

    final initialVal = _editing != null
        ? _editing!.valueInUnit(_unit)
        : (_unit == AppConstant.unitMmol ? 5.5 : 80.0);
    _valueController = TextEditingController(
      text: initialVal.toStringAsFixed(1),
    );
    _noteController = TextEditingController(text: _editing?.note ?? '');
    _selectedTags = List<String>.from(_editing?.tags ?? const []);
    _showDescriptionField = _noteController.text.isNotEmpty;
    _showNoteSection = _selectedTags.isNotEmpty || _showDescriptionField;
    _atStart = _input;
    super.initState();
  }

  late final Object _atStart;

  /// Everything the user can change here.
  Object get _input => (
        _valueController.text,
        _unit,
        _condition,
        _dateTime,
        _noteController.text,
        _selectedTags.join('\n'),
      );

  @override
  bool get hasUnsavedInput => _saving || _input != _atStart;

  void _logClick(String element) =>
      LogEventManager.logClick(analyticsScreenName, element);

  void _openNotesTagSheet() {
    _logClick('add_tag');
    showNotesTagSheet(
      context: context,
      selectedTags: _selectedTags,
      onSave: (tags) {
        setState(() {
          _selectedTags = tags;
          _showNoteSection = tags.isNotEmpty || _showDescriptionField;
        });
      },
    );
  }

  @override
  void dispose() {
    _valueController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  double get _currentMgDl {
    final parsed = double.tryParse(_valueController.text.trim()) ?? 80.0;
    return _unit == AppConstant.unitMmol
        ? parsed * AppConstant.mmolToMgDlFactor
        : parsed;
  }

  void _toggleUnit(String newUnit) {
    if (_unit == newUnit) return;
    final mgDl = _currentMgDl;
    setState(() {
      _unit = newUnit;
      final converted = newUnit == AppConstant.unitMmol
          ? mgDl / AppConstant.mmolToMgDlFactor
          : mgDl;
      _valueController.text = converted.toStringAsFixed(1);
    });
    LogEventManager.logRecordUnitToggle(newUnit);
  }

  bool _saving = false;

  Future<void> _save() async {
    if (_saving) return;
    _saving = true;
    _logClick('save');
    final now = DateTime.now();
    final safeDateTime = _dateTime.isAfter(now) ? now : _dateTime;
    final mgDl = _currentMgDl.clamp(AppConstant.minMgDl, AppConstant.maxMgDl);
    bool showRatePrompt = false;
    if (_editing == null) {
      showRatePrompt = await tracker.addRecord(
        valueMgDl: mgDl,
        condition: _condition,
        dateTime: safeDateTime,
        note: _noteController.text.trim(),
        tags: _selectedTags,
      );
    } else {
      await tracker.updateRecord(
        _editing!.copyWith(
          valueMgDl: mgDl,
          condition: _condition,
          dateTime: safeDateTime,
          note: _noteController.text.trim(),
          tags: _selectedTags,
        ),
      );
    }

    if (!mounted) return;
    await ADService.showInterstitial(ADLabelKey.recordSaveAd);
    if (!mounted) return;
    // After the ad, which would cover it.
    AppToast.show(
      _editing == null
          ? AppStrings.recordSaved.tr
          : AppStrings.recordUpdated.tr,
    );
    Get.back();

    if (showRatePrompt) RateUsPrompt.onRecordSaved();
  }

  Future<void> _confirmDelete() async {
    final record = _editing;
    if (record == null) return;
    _logClick('delete');
    final ok = await showConfirmSheet(
      context: context,
      name: 'delete_sheet',
      icon: Icons.delete_outline_rounded,
      title: AppStrings.deleteRecordTitle.tr,
      message: AppStrings.deleteRecordMsg.tr,
      detail: '${record.formattedValue(_unit)} $_unit  ·  '
          '${AppDate.dateTime(record.dateTime)}',
      confirmText: AppStrings.delete.tr,
      isDestructive: true,
    );
    if (ok) {
      await tracker.deleteRecord(record.id);
      AppToast.show(AppStrings.recordDeleted.tr);
      Get.back();
    }
  }

  @override
  Widget build(BuildContext context) {
    final range = rangeController.rangeFor(_condition);
    final status = range.classify(_currentMgDl);

    return Scaffold(
      backgroundColor: AppColors.appBackground,
      appBar: AppBar(
        backgroundColor: AppColors.appBackground,
        elevation: 0,
        leading: BackAdPopScope(
          buttonKey: backAdKey,
          child: IconButton(
            icon: Icon(Icons.close_rounded, color: AppColors.primaryText),
            onPressed: goBack,
          ),
        ),
        title: Text(
          _editing == null ? AppStrings.newRecord.tr : AppStrings.editRecord.tr,
          style: TextStyle(
            color: AppColors.primaryText,
            fontSize: FontSizes.text19,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          if (_editing != null)
            IconButton(
              icon: Icon(
                Icons.delete_outline_rounded,
                color: AppColors.danger,
              ),
              onPressed: _confirmDelete,
            ),
        ],
      ),
      body: Column(
        children: [
          const _RecordAd(AdPosition.top),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Condition selector card
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      _logClick('condition');
                      showConditionPickerSheet(
                        context: context,
                        selected: _condition,
                        onSelect: (c) {
                          if (c == null) return;
                          setState(() => _condition = c);
                          LogEventManager.logRecordConditionSelect(c.key);
                        },
                      );
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: AppTheme.card(14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  AppStrings.condition.tr,
                                  style: TextStyle(
                                    color: AppColors.secondaryText,
                                    fontSize: FontSizes.text12,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _condition.labelKey.tr,
                                  style: TextStyle(
                                    color: AppColors.primaryText,
                                    fontSize: FontSizes.text17,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.edit_rounded,
                            color: AppColors.secondaryText,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Big numeric input card + Unit toggle pills
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Container(
                          height: 86,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.deepSurface,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: TextField(
                            controller: _valueController,
                            textAlign: TextAlign.center,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            onChanged: (_) => setState(() {}),
                            style: TextStyle(
                              color: AppColors.primaryText,
                              fontSize: FontSizes.text44,
                              fontWeight: FontWeight.w800,
                            ),
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        children: [
                          _UnitToggleChip(
                            label: AppConstant.unitMgDl,
                            selected: _unit == AppConstant.unitMgDl,
                            onTap: () => _toggleUnit(AppConstant.unitMgDl),
                          ),
                          const SizedBox(height: 8),
                          _UnitToggleChip(
                            label: AppConstant.unitMmol,
                            selected: _unit == AppConstant.unitMmol,
                            onTap: () => _toggleUnit(AppConstant.unitMmol),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Color-coded target range legend with active pointer
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.deepSurface.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        _RangeLegendRow(
                          label: AppStrings.statusLow.tr,
                          value: range.lowLabel(_unit),
                          color: AppColors.statusLow,
                          active: status == BloodSugarStatus.low,
                        ),
                        const SizedBox(height: 8),
                        _RangeLegendRow(
                          label: AppStrings.statusNormal.tr,
                          value: range.normalLabel(_unit),
                          color: AppColors.statusNormal,
                          active: status == BloodSugarStatus.normal,
                        ),
                        const SizedBox(height: 8),
                        _RangeLegendRow(
                          label: AppStrings.statusPreDiabetes.tr,
                          value: range.preDiabetesLabel(_unit),
                          color: AppColors.statusPreDiabetes,
                          active: status == BloodSugarStatus.preDiabetes,
                        ),
                        const SizedBox(height: 8),
                        _RangeLegendRow(
                          label: AppStrings.statusDiabetes.tr,
                          value: range.diabetesLabel(_unit),
                          color: AppColors.statusDiabetes,
                          active: status == BloodSugarStatus.diabetes,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Edit Target Range pill button
                  Center(
                    child: Material(
                      color: AppColors.cardSurface,
                      shape: StadiumBorder(
                        side: BorderSide(color: AppColors.dividerColor),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(24),
                        onTap: () async {
                          _logClick('target_range');
                          await Get.toNamed(AppRoutes.editTargetRange);
                          if (mounted) setState(() {});
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 10,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.edit_rounded,
                                size: 15,
                                color: AppColors.primaryText,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                AppStrings.editTargetRange.tr,
                                style: TextStyle(
                                  color: AppColors.primaryText,
                                  fontSize: FontSizes.text13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Date & Time rounded card container (matches screenshot 2)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    decoration: AppTheme.card(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              AppStrings.dateAndTime.tr,
                              style: TextStyle(
                                color: AppColors.primaryText,
                                fontSize: FontSizes.text17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                _logClick('note');
                                setState(
                                  () => _showNoteSection = !_showNoteSection,
                                );
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 4,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      AppStrings.note.tr,
                                      style: TextStyle(
                                        color: AppColors.accent,
                                        fontSize: FontSizes.text14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    AnimatedSwitcher(
                                      duration: const Duration(
                                        milliseconds: 180,
                                      ),
                                      transitionBuilder: (child, anim) =>
                                          ScaleTransition(
                                            scale: anim,
                                            child: child,
                                          ),
                                      child: Icon(
                                        _showNoteSection
                                            ? Icons.remove_rounded
                                            : Icons.add_rounded,
                                        key: ValueKey(_showNoteSection),
                                        color: AppColors.accent,
                                        size: 19,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        AnimatedSize(
                          duration: const Duration(milliseconds: 240),
                          curve: Curves.easeInOutCubic,
                          alignment: Alignment.topCenter,
                          child: _showNoteSection
                              ? Padding(
                                  padding: const EdgeInsets.only(top: 10),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // Badges trigger + optional description toggle + selected badges
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          GestureDetector(
                                            onTap: _openNotesTagSheet,
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 7,
                                              ),
                                              decoration: BoxDecoration(
                                                color: AppColors.deepSurface,
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    Icons.edit_rounded,
                                                    color: AppColors.accent,
                                                    size: 14,
                                                  ),
                                                  SizedBox(width: 5),
                                                  Text(
                                                    AppStrings.badges.tr,
                                                    style: TextStyle(
                                                      color:
                                                          AppColors.accent,
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          GestureDetector(
                                            onTap: () {
                                              _logClick('description');
                                              setState(
                                                () => _showDescriptionField =
                                                    !_showDescriptionField,
                                              );
                                            },
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 7,
                                              ),
                                              decoration: BoxDecoration(
                                                color: _showDescriptionField
                                                    ? AppColors.dividerColor
                                                    : AppColors.deepSurface,
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    _showDescriptionField
                                                        ? Icons.remove_rounded
                                                        : Icons.notes_rounded,
                                                    color: AppColors.primaryText,
                                                    size: 14,
                                                  ),
                                                  const SizedBox(width: 5),
                                                  Text(
                                                    _showDescriptionField
                                                        ? AppStrings.hideDescription.tr
                                                        : AppStrings.addDescription.tr,
                                                    style: TextStyle(
                                                      color:
                                                          AppColors.primaryText,
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          ..._selectedTags.map(
                                            (tag) => Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 7,
                                              ),
                                              decoration: BoxDecoration(
                                                color: AppColors.accentFill,
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Text(
                                                    noteTagLabel(tag),
                                                    style: TextStyle(
                                                      color:
                                                          AppColors.onAccent,
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 5),
                                                  GestureDetector(
                                                    onTap: () {
                                                      _logClick('tag_remove');
                                                      setState(
                                                        () => _selectedTags
                                                            .remove(tag),
                                                      );
                                                    },
                                                    child: Icon(
                                                      Icons.close_rounded,
                                                      color:
                                                          AppColors.onAccent,
                                                      size: 13,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      // Optional description text field — hidden unless user clicks "Add desc"
                                      AnimatedSize(
                                        duration:
                                            const Duration(milliseconds: 220),
                                        curve: Curves.easeInOutCubic,
                                        alignment: Alignment.topCenter,
                                        child: _showDescriptionField
                                            ? Padding(
                                                padding: const EdgeInsets.only(
                                                  top: 10,
                                                ),
                                                child: CommonTextField(
                                                  controller: _noteController,
                                                  hintText:
                                                      AppStrings.addNoteHint.tr,
                                                  maxLines: 2,
                                                ),
                                              )
                                            : const SizedBox(
                                                width: double.infinity,
                                              ),
                                      ),
                                    ],
                                  ),
                                )
                              : const SizedBox(width: double.infinity),
                        ),
                        const SizedBox(height: 10),
                        _FlatDateTimePicker(
                          initialDateTime: _dateTime,
                          onChanged: (dt) => _dateTime = dt,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Pinned SAVE button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: CommonButton(
              text: AppStrings.save.tr,
              backgroundColor: AppColors.accentFill,
              onTap: _save,
            ),
          ),
          const _RecordAd(AdPosition.bottom, spaceWithout: 18),
        ],
      ),
    );
  }
}

class _RecordAd extends StatelessWidget {
  const _RecordAd(this.position, {this.spaceWithout = 0});

  final AdPosition position;
  final double spaceWithout;

  @override
  Widget build(BuildContext context) {
    // Hidden, not removed, while typing: the same ad comes back afterwards.
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Visibility(
          visible: !typing,
          maintainState: true,
          child: DynamicAdWidget(
            adLabel: ADLabelKey.recordBottomAd,
            position: position,
            padding: DynamicAdWidget.atEdge,
            spaceWithout: spaceWithout,
          ),
        ),
        if (typing) SizedBox(height: spaceWithout),
      ],
    );
  }
}

class _UnitToggleChip extends StatelessWidget {
  const _UnitToggleChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 104,
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.accentFill : AppColors.cardSurface,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: selected ? AppColors.onAccent : AppColors.secondaryText,
              fontSize: FontSizes.text14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _RangeLegendRow extends StatelessWidget {
  const _RangeLegendRow({
    required this.label,
    required this.value,
    required this.color,
    required this.active,
  });

  final String label;
  final String value;
  final Color color;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 16,
          child: active
              ? Icon(
                  Icons.arrow_right_rounded,
                  color: AppColors.primaryText,
                  size: 18,
                )
              : null,
        ),
        Expanded(
          flex: 5,
          child: Text(
            label,
            style: TextStyle(
              color: active ? AppColors.primaryText : AppColors.secondaryText,
              fontSize: FontSizes.text13,
              fontWeight: active ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          flex: 5,
          child: Text(
            value,
            // Keeps "< 72" from turning into "72 >" in Arabic.
            textDirection: TextDirection.ltr,
            style: TextStyle(
              color: active ? AppColors.primaryText : AppColors.secondaryText,
              fontSize: FontSizes.text13,
              fontWeight: active ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }
}

/// 4-column flat (non-circular) Date & Time snapping picker matching screenshot 2:
/// [ Year ] [ Month Day ] [ Hour ] : [ Minute ]
class _FlatDateTimePicker extends StatefulWidget {
  const _FlatDateTimePicker({
    required this.initialDateTime,
    required this.onChanged,
  });

  final DateTime initialDateTime;
  final ValueChanged<DateTime> onChanged;

  @override
  State<_FlatDateTimePicker> createState() => _FlatDateTimePickerState();
}

class _FlatDateTimePickerState extends State<_FlatDateTimePicker> {
  static const int _startYear = 2020;
  static const double _itemExtent = 38;

  late final DateTime _now;
  late int _year;
  late int _month;
  late int _day;
  late int _hour;
  late int _minute;

  late final List<int> _years;

  late final FixedExtentScrollController _yearCtrl;
  late final FixedExtentScrollController _dayCtrl;
  late final FixedExtentScrollController _hourCtrl;
  late final FixedExtentScrollController _minuteCtrl;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    final raw = widget.initialDateTime;
    final init = raw.isAfter(_now) ? _now : raw;

    _year = init.year.clamp(_startYear, _now.year);
    _month = init.month;
    _day = init.day;
    _hour = init.hour;
    _minute = init.minute;

    _years = List.generate(_now.year - _startYear + 1, (i) => _startYear + i);

    final days = _daysForYear(_year);
    final initialDayIndex = days.indexWhere(
      (d) => d.month == _month && d.day == _day,
    );

    _yearCtrl = FixedExtentScrollController(initialItem: _year - _startYear);
    _dayCtrl = FixedExtentScrollController(
      initialItem: initialDayIndex >= 0 ? initialDayIndex : days.length - 1,
    );
    _hourCtrl = FixedExtentScrollController(initialItem: _hour);
    _minuteCtrl = FixedExtentScrollController(initialItem: _minute);
  }

  List<DateTime> _daysForYear(int year) {
    final start = DateTime(year, 1, 1);
    final end = year == _now.year
        ? DateTime(_now.year, _now.month, _now.day)
        : DateTime(year, 12, 31);
    final total = end.difference(start).inDays + 1;
    return List.generate(total, (i) => start.add(Duration(days: i)));
  }

  bool get _isToday =>
      _year == _now.year && _month == _now.month && _day == _now.day;

  int get _maxHour => _isToday ? _now.hour : 23;

  int get _maxMinute => (_isToday && _hour == _now.hour) ? _now.minute : 59;

  void _clampAndEmit() {
    final days = _daysForYear(_year);
    int dayIdx = days.indexWhere((d) => d.month == _month && d.day == _day);
    if (dayIdx < 0) {
      dayIdx = days.length - 1;
      _month = days[dayIdx].month;
      _day = days[dayIdx].day;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_dayCtrl.hasClients) _dayCtrl.jumpToItem(dayIdx);
      });
    }

    if (_hour > _maxHour) {
      _hour = _maxHour;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_hourCtrl.hasClients) _hourCtrl.jumpToItem(_hour);
      });
    }

    if (_minute > _maxMinute) {
      _minute = _maxMinute;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_minuteCtrl.hasClients) _minuteCtrl.jumpToItem(_minute);
      });
    }

    final candidate = DateTime(_year, _month, _day, _hour, _minute);
    widget.onChanged(candidate.isAfter(_now) ? _now : candidate);
  }

  @override
  void dispose() {
    _yearCtrl.dispose();
    _dayCtrl.dispose();
    _hourCtrl.dispose();
    _minuteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dayFmt = AppDate.monthDay;
    final days = _daysForYear(_year);
    final dayIdx = days
        .indexWhere((d) => d.month == _month && d.day == _day)
        .clamp(0, days.length - 1);
    final hourCount = _maxHour + 1;
    final minuteCount = _maxMinute + 1;

    return SizedBox(
      height: _itemExtent * 3,
      child: Row(
        // Hour before minute in Arabic too.
        textDirection: TextDirection.ltr,
        children: [
          // Year column (blocked after current year)
          Expanded(
            flex: 22,
            child: _FlatWheelColumn(
              controller: _yearCtrl,
              itemExtent: _itemExtent,
              itemCount: _years.length,
              selectedIndex: _year - _startYear,
              labelBuilder: (i) => _years[i].toString(),
              onSelectedItemChanged: (i) {
                setState(() {
                  _year = _years[i];
                  _clampAndEmit();
                });
              },
            ),
          ),
          const SizedBox(width: 10),
          // Month & Day column (blocked after today)
          Expanded(
            flex: 28,
            child: _FlatWheelColumn(
              controller: _dayCtrl,
              itemExtent: _itemExtent,
              itemCount: days.length,
              selectedIndex: dayIdx,
              labelBuilder: (i) => dayFmt.format(days[i]),
              onSelectedItemChanged: (i) {
                if (i < 0 || i >= days.length) return;
                setState(() {
                  _month = days[i].month;
                  _day = days[i].day;
                  _clampAndEmit();
                });
              },
            ),
          ),
          const SizedBox(width: 10),
          // Hour column (blocked after current hour when today)
          Expanded(
            flex: 16,
            child: _FlatWheelColumn(
              controller: _hourCtrl,
              itemExtent: _itemExtent,
              itemCount: hourCount,
              selectedIndex: _hour.clamp(0, hourCount - 1),
              labelBuilder: (i) => i.toString().padLeft(2, '0'),
              onSelectedItemChanged: (i) {
                if (i < 0 || i >= hourCount) return;
                setState(() {
                  _hour = i;
                  _clampAndEmit();
                });
              },
            ),
          ),
          // Colon separator
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              ':',
              style: TextStyle(
                color: AppColors.secondaryText.withValues(alpha: 0.7),
                fontSize: FontSizes.text17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          // Minute column (blocked after current minute when today & current hour)
          Expanded(
            flex: 16,
            child: _FlatWheelColumn(
              controller: _minuteCtrl,
              itemExtent: _itemExtent,
              itemCount: minuteCount,
              selectedIndex: _minute.clamp(0, minuteCount - 1),
              labelBuilder: (i) => i.toString().padLeft(2, '0'),
              onSelectedItemChanged: (i) {
                if (i < 0 || i >= minuteCount) return;
                setState(() {
                  _minute = i;
                  _clampAndEmit();
                });
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FlatWheelColumn extends StatelessWidget {
  const _FlatWheelColumn({
    required this.controller,
    required this.itemExtent,
    required this.itemCount,
    required this.selectedIndex,
    required this.labelBuilder,
    required this.onSelectedItemChanged,
  });

  final FixedExtentScrollController controller;
  final double itemExtent;
  final int itemCount;
  final int selectedIndex;
  final String Function(int index) labelBuilder;
  final ValueChanged<int> onSelectedItemChanged;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        IgnorePointer(
          child: SizedBox(
            height: itemExtent,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  height: 1,
                  color: AppColors.secondaryText.withValues(alpha: 0.35),
                ),
                Container(
                  height: 1,
                  color: AppColors.secondaryText.withValues(alpha: 0.35),
                ),
              ],
            ),
          ),
        ),
        ListWheelScrollView.useDelegate(
          controller: controller,
          itemExtent: itemExtent,
          physics: const FixedExtentScrollPhysics(),
          diameterRatio: 100.0,
          perspective: 0.00001,
          useMagnifier: false,
          overAndUnderCenterOpacity: 1.0,
          onSelectedItemChanged: onSelectedItemChanged,
          childDelegate: ListWheelChildBuilderDelegate(
            childCount: itemCount,
            builder: (context, index) {
              final isSelected = index == selectedIndex;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => controller.animateToItem(
                  index,
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                ),
                child: Center(
                  child: Text(
                    labelBuilder(index),
                    style: TextStyle(
                      color: isSelected
                          ? AppColors.primaryText
                          : AppColors.secondaryText.withValues(alpha: 0.55),
                      fontSize: FontSizes.text15,
                      fontWeight: isSelected
                          ? FontWeight.w800
                          : FontWeight.w500,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
