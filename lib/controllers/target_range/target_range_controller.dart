import 'dart:convert';
import 'package:get/get.dart';

import '../../data/models/blood_sugar_record_model.dart';
import '../../data/models/target_range_model.dart';
import '../../services/log_event_manager.dart';
import '../../utils/pref_service.dart';

class TargetRangeController extends GetxController {
  final ranges = <SugarCondition, TargetRangeModel>{}.obs;

  @override
  void onInit() {
    super.onInit();
    loadRanges();
  }

  void loadRanges() {
    final defaults = TargetRangeModel.defaults();
    final raw = PrefService.getString(PrefService.savedTargetRanges);
    if (raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        decoded.forEach((key, value) {
          final cond = SugarConditionExt.fromKey(key);
          defaults[cond] =
              TargetRangeModel.fromJson(value as Map<String, dynamic>);
        });
      } catch (_) {}
    }
    ranges.assignAll(defaults);
  }

  Future<void> _saveRanges() async {
    final map = <String, dynamic>{};
    ranges.forEach((key, value) {
      map[key.key] = value.toJson();
    });
    await PrefService.setValue(PrefService.savedTargetRanges, jsonEncode(map));
  }

  TargetRangeModel rangeFor(SugarCondition condition) {
    final specific = ranges[condition];
    if (specific != null && specific.enabled) return specific;
    return ranges[SugarCondition.defaultCondition] ??
        TargetRangeModel.defaults()[SugarCondition.defaultCondition]!;
  }

  BloodSugarStatus classify(double valueMgDl, SugarCondition condition) {
    return rangeFor(condition).classify(valueMgDl);
  }

  Future<void> toggleCondition(SugarCondition condition, bool enabled) async {
    final current = ranges[condition] ?? TargetRangeModel.defaults()[condition]!;
    ranges[condition] = current.copyWith(enabled: enabled);
    ranges.refresh();
    await _saveRanges();
    LogEventManager.logTargetRangeToggle(
      condition: condition.key,
      enabled: enabled,
    );
  }

  Future<void> updateThresholds({
    required SugarCondition condition,
    required double lowMaxMgDl,
    required double normalMaxMgDl,
    required double preDiabetesMaxMgDl,
  }) async {
    final current = ranges[condition] ?? TargetRangeModel.defaults()[condition]!;
    ranges[condition] = current.copyWith(
      lowMaxMgDl: lowMaxMgDl,
      normalMaxMgDl: normalMaxMgDl,
      preDiabetesMaxMgDl: preDiabetesMaxMgDl,
    );
    ranges.refresh();
    await _saveRanges();
    LogEventManager.logTargetRangeUpdate(condition.key);
  }
}
