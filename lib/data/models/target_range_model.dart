import '../models/blood_sugar_record_model.dart';
import '../../constant/app_constant.dart';

/// Blood sugar threshold values stored canonically in mg/dL.
///   Low:          < lowMax
///   Normal:       lowMax <= v < normalMax
///   Pre-diabetes: normalMax <= v < preDiabetesMax
///   Diabetes:     >= preDiabetesMax
class TargetRangeModel {
  final SugarCondition condition;
  final bool enabled;
  final double lowMaxMgDl;
  final double normalMaxMgDl;
  final double preDiabetesMaxMgDl;

  const TargetRangeModel({
    required this.condition,
    this.enabled = false,
    required this.lowMaxMgDl,
    required this.normalMaxMgDl,
    required this.preDiabetesMaxMgDl,
  });

  BloodSugarStatus classify(double valueMgDl) {
    if (valueMgDl < lowMaxMgDl) return BloodSugarStatus.low;
    if (valueMgDl < normalMaxMgDl) return BloodSugarStatus.normal;
    if (valueMgDl < preDiabetesMaxMgDl) return BloodSugarStatus.preDiabetes;
    return BloodSugarStatus.diabetes;
  }

  String formatNum(double mgDl, String unit) {
    if (unit == AppConstant.unitMmol) {
      return (mgDl / AppConstant.mmolToMgDlFactor).toStringAsFixed(1);
    }
    return mgDl.round().toString();
  }

  String lowLabel(String unit) => '< ${formatNum(lowMaxMgDl, unit)}';
  String normalLabel(String unit) =>
      '${formatNum(lowMaxMgDl, unit)} ~ ${formatNum(normalMaxMgDl, unit)}';
  String preDiabetesLabel(String unit) =>
      '${formatNum(normalMaxMgDl, unit)} ~ ${formatNum(preDiabetesMaxMgDl, unit)}';
  String diabetesLabel(String unit) =>
      '≥ ${formatNum(preDiabetesMaxMgDl, unit)}';

  Map<String, dynamic> toJson() => {
    'condition': condition.key,
    'enabled': enabled,
    'lowMaxMgDl': lowMaxMgDl,
    'normalMaxMgDl': normalMaxMgDl,
    'preDiabetesMaxMgDl': preDiabetesMaxMgDl,
  };

  factory TargetRangeModel.fromJson(Map<String, dynamic> json) {
    return TargetRangeModel(
      condition: SugarConditionExt.fromKey(json['condition']?.toString() ?? ''),
      enabled: json['enabled'] == true,
      lowMaxMgDl: (json['lowMaxMgDl'] as num?)?.toDouble() ?? 72,
      normalMaxMgDl: (json['normalMaxMgDl'] as num?)?.toDouble() ?? 99,
      preDiabetesMaxMgDl:
          (json['preDiabetesMaxMgDl'] as num?)?.toDouble() ?? 126,
    );
  }

  TargetRangeModel copyWith({
    bool? enabled,
    double? lowMaxMgDl,
    double? normalMaxMgDl,
    double? preDiabetesMaxMgDl,
  }) {
    return TargetRangeModel(
      condition: condition,
      enabled: enabled ?? this.enabled,
      lowMaxMgDl: lowMaxMgDl ?? this.lowMaxMgDl,
      normalMaxMgDl: normalMaxMgDl ?? this.normalMaxMgDl,
      preDiabetesMaxMgDl: preDiabetesMaxMgDl ?? this.preDiabetesMaxMgDl,
    );
  }

  /// Default thresholds matching the reference video exactly (in mg/dL).
  static Map<SugarCondition, TargetRangeModel> defaults() => {
    SugarCondition.defaultCondition: const TargetRangeModel(
      condition: SugarCondition.defaultCondition,
      enabled: true,
      lowMaxMgDl: 72,
      normalMaxMgDl: 99,
      preDiabetesMaxMgDl: 126,
    ),
    SugarCondition.fasting: const TargetRangeModel(
      condition: SugarCondition.fasting,
      enabled: false,
      lowMaxMgDl: 72,
      normalMaxMgDl: 99,
      preDiabetesMaxMgDl: 126,
    ),
    SugarCondition.beforeMeal: const TargetRangeModel(
      condition: SugarCondition.beforeMeal,
      enabled: false,
      lowMaxMgDl: 72,
      normalMaxMgDl: 99,
      preDiabetesMaxMgDl: 126,
    ),
    SugarCondition.afterMeal1h: const TargetRangeModel(
      condition: SugarCondition.afterMeal1h,
      enabled: true,
      lowMaxMgDl: 72,
      normalMaxMgDl: 140,
      preDiabetesMaxMgDl: 153,
    ),
    SugarCondition.afterMeal2h: const TargetRangeModel(
      condition: SugarCondition.afterMeal2h,
      enabled: true,
      lowMaxMgDl: 72,
      normalMaxMgDl: 85,
      preDiabetesMaxMgDl: 126,
    ),
    SugarCondition.asleep: const TargetRangeModel(
      condition: SugarCondition.asleep,
      enabled: false,
      lowMaxMgDl: 72,
      normalMaxMgDl: 99,
      preDiabetesMaxMgDl: 126,
    ),
    SugarCondition.beforeExercise: const TargetRangeModel(
      condition: SugarCondition.beforeExercise,
      enabled: false,
      lowMaxMgDl: 72,
      normalMaxMgDl: 99,
      preDiabetesMaxMgDl: 126,
    ),
    SugarCondition.afterExercise: const TargetRangeModel(
      condition: SugarCondition.afterExercise,
      enabled: false,
      lowMaxMgDl: 72,
      normalMaxMgDl: 99,
      preDiabetesMaxMgDl: 126,
    ),
  };
}
