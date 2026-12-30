import 'dart:convert';
import 'package:get/get.dart';

import '../../constant/app_constant.dart';
import '../../data/models/blood_sugar_record_model.dart';
import '../../services/log_event_manager.dart';
import '../../services/rate_us_service.dart';
import '../../utils/pref_service.dart';
import '../target_range/target_range_controller.dart';

class TrackerController extends GetxController {
  final records = <BloodSugarRecordModel>[].obs;
  final unit = AppConstant.unitMgDl.obs;
  /// null means "All conditions"
  final selectedFilter = Rxn<SugarCondition>();
  final selectedChartIndex = Rxn<int>();
  final averageDays = 3.obs;

  static const String _prefAverageDays = 'average_days_v1';

  TargetRangeController get rangeController =>
      Get.find<TargetRangeController>();

  @override
  void onInit() {
    super.onInit();
    loadUnit();
    loadRecords();
    final savedDays = PrefService.getInt(_prefAverageDays);
    if (savedDays >= 3 && savedDays <= 7) {
      averageDays.value = savedDays;
    }
  }

  Future<void> setAverageDays(int days) async {
    final clamped = days.clamp(3, 7);
    averageDays.value = clamped;
    await PrefService.setValue(_prefAverageDays, clamped);
  }

  void loadUnit() {
    final saved = PrefService.getString(PrefService.bloodSugarUnit);
    unit.value = saved.isNotEmpty ? saved : AppConstant.unitMgDl;
  }

  Future<void> setUnit(String newUnit) async {
    unit.value = newUnit;
    await PrefService.setValue(PrefService.bloodSugarUnit, newUnit);
    LogEventManager.logSettingsUnitChange(newUnit);
  }

  void loadRecords() {
    final raw = PrefService.getString(PrefService.savedRecords);
    if (raw.isEmpty) {
      records.clear();
      return;
    }
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      final parsed = list
          .map((e) => BloodSugarRecordModel.fromJson(e as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
      records.assignAll(parsed);
    } catch (_) {
      records.clear();
    }
  }

  Future<void> _saveRecords() async {
    final encoded = jsonEncode(records.map((e) => e.toJson()).toList());
    await PrefService.setValue(PrefService.savedRecords, encoded);
  }

  List<BloodSugarRecordModel> get filteredRecords {
    final f = selectedFilter.value;
    if (f == null) return records;
    return records.where((r) => r.condition == f).toList();
  }

  void setFilter(SugarCondition? condition) {
    selectedFilter.value = condition;
    selectedChartIndex.value = null;
    LogEventManager.logTrackerFilterClick(condition?.key ?? 'all');
  }

  BloodSugarRecordModel? get latestRecord {
    final list = filteredRecords;
    return list.isEmpty ? null : list.first;
  }

  double? get averageForSelectedDaysMgDl {
    final list = filteredRecords;
    if (list.isEmpty) return null;
    final cutoff =
        DateTime.now().subtract(Duration(days: averageDays.value));
    final recent = list.where((r) => r.dateTime.isAfter(cutoff)).toList();
    final source = recent.isNotEmpty ? recent : list;
    final sum = source.fold<double>(0, (acc, r) => acc + r.valueMgDl);
    return sum / source.length;
  }

  double? get average3DaysMgDl => averageForSelectedDaysMgDl;

  String formatValueFromMgDl(double mgDl) {
    final val = unit.value == AppConstant.unitMmol
        ? mgDl / AppConstant.mmolToMgDlFactor
        : mgDl;
    return val.toStringAsFixed(1);
  }

  BloodSugarStatus statusOf(BloodSugarRecordModel record) {
    return rangeController.classify(record.valueMgDl, record.condition);
  }

  Future<bool> addRecord({
    required double valueMgDl,
    required SugarCondition condition,
    required DateTime dateTime,
    String note = '',
    List<String> tags = const [],
  }) async {
    final record = BloodSugarRecordModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      valueMgDl: valueMgDl,
      condition: condition,
      dateTime: dateTime,
      note: note,
      tags: tags,
    );
    records.add(record);
    records.sort((a, b) => b.dateTime.compareTo(a.dateTime));
    await _saveRecords();
    await RateUsService.incrementSaveCount();
    LogEventManager.logRecordSave(
      value: valueMgDl,
      unit: unit.value,
      condition: condition.key,
      status: statusOf(record).key,
    );
    return RateUsService.shouldShowAfterSave();
  }

  Future<void> updateRecord(BloodSugarRecordModel updated) async {
    final idx = records.indexWhere((r) => r.id == updated.id);
    if (idx == -1) return;
    records[idx] = updated;
    records.sort((a, b) => b.dateTime.compareTo(a.dateTime));
    records.refresh();
    await _saveRecords();
    LogEventManager.logRecordUpdate(
      id: updated.id,
      status: statusOf(updated).key,
    );
  }

  Future<void> deleteRecord(String id) async {
    records.removeWhere((r) => r.id == id);
    await _saveRecords();
    LogEventManager.logRecordDelete(id: id);
  }
}
