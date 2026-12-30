import 'package:flutter/material.dart';
import '../../constant/app_constant.dart';
import '../../constant/app_strings.dart';
import '../../theme/app_colors.dart';

enum BloodSugarStatus { low, normal, preDiabetes, diabetes }

extension BloodSugarStatusExt on BloodSugarStatus {
  String get key {
    switch (this) {
      case BloodSugarStatus.low:
        return 'low';
      case BloodSugarStatus.normal:
        return 'normal';
      case BloodSugarStatus.preDiabetes:
        return 'pre_diabetes';
      case BloodSugarStatus.diabetes:
        return 'diabetes';
    }
  }

  String get labelKey {
    switch (this) {
      case BloodSugarStatus.low:
        return AppStrings.statusLow;
      case BloodSugarStatus.normal:
        return AppStrings.statusNormal;
      case BloodSugarStatus.preDiabetes:
        return AppStrings.statusPreDiabetes;
      case BloodSugarStatus.diabetes:
        return AppStrings.statusDiabetes;
    }
  }

  Color get color {
    switch (this) {
      case BloodSugarStatus.low:
        return AppColors.statusLow;
      case BloodSugarStatus.normal:
        return AppColors.statusNormal;
      case BloodSugarStatus.preDiabetes:
        return AppColors.statusPreDiabetes;
      case BloodSugarStatus.diabetes:
        return AppColors.statusDiabetes;
    }
  }
}

enum SugarCondition {
  defaultCondition,
  fasting,
  beforeMeal,
  afterMeal1h,
  afterMeal2h,
  asleep,
  beforeExercise,
  afterExercise,
}

extension SugarConditionExt on SugarCondition {
  String get key {
    switch (this) {
      case SugarCondition.defaultCondition:
        return 'default';
      case SugarCondition.fasting:
        return 'fasting';
      case SugarCondition.beforeMeal:
        return 'before_meal';
      case SugarCondition.afterMeal1h:
        return 'after_meal_1h';
      case SugarCondition.afterMeal2h:
        return 'after_meal_2h';
      case SugarCondition.asleep:
        return 'asleep';
      case SugarCondition.beforeExercise:
        return 'before_exercise';
      case SugarCondition.afterExercise:
        return 'after_exercise';
    }
  }

  String get labelKey {
    switch (this) {
      case SugarCondition.defaultCondition:
        return AppStrings.condDefault;
      case SugarCondition.fasting:
        return AppStrings.condFasting;
      case SugarCondition.beforeMeal:
        return AppStrings.condBeforeMeal;
      case SugarCondition.afterMeal1h:
        return AppStrings.condAfterMeal1h;
      case SugarCondition.afterMeal2h:
        return AppStrings.condAfterMeal2h;
      case SugarCondition.asleep:
        return AppStrings.condAsleep;
      case SugarCondition.beforeExercise:
        return AppStrings.condBeforeExercise;
      case SugarCondition.afterExercise:
        return AppStrings.condAfterExercise;
    }
  }

  static SugarCondition fromKey(String key) {
    return SugarCondition.values.firstWhere(
      (e) => e.key == key,
      orElse: () => SugarCondition.defaultCondition,
    );
  }
}

class BloodSugarRecordModel {
  final String id;
  /// Stored canonically in mg/dL so switching units never loses precision.
  final double valueMgDl;
  final SugarCondition condition;
  final DateTime dateTime;
  final String note;
  final List<String> tags;

  BloodSugarRecordModel({
    required this.id,
    required this.valueMgDl,
    required this.condition,
    required this.dateTime,
    this.note = '',
    this.tags = const [],
  });

  double valueInUnit(String unit) {
    if (unit == AppConstant.unitMmol) {
      return valueMgDl / AppConstant.mmolToMgDlFactor;
    }
    return valueMgDl;
  }

  String formattedValue(String unit) {
    final v = valueInUnit(unit);
    return v.toStringAsFixed(1);
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'valueMgDl': valueMgDl,
    'condition': condition.key,
    'dateTime': dateTime.toIso8601String(),
    'note': note,
    'tags': tags,
  };

  factory BloodSugarRecordModel.fromJson(Map<String, dynamic> json) {
    final rawTags = json['tags'];
    final parsedTags = rawTags is List
        ? rawTags.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : const <String>[];
    return BloodSugarRecordModel(
      id: json['id']?.toString() ?? '',
      valueMgDl: (json['valueMgDl'] as num?)?.toDouble() ?? 80.0,
      condition: SugarConditionExt.fromKey(json['condition']?.toString() ?? ''),
      dateTime: DateTime.tryParse(json['dateTime']?.toString() ?? '') ??
          DateTime.now(),
      note: json['note']?.toString() ?? '',
      tags: parsedTags,
    );
  }

  BloodSugarRecordModel copyWith({
    String? id,
    double? valueMgDl,
    SugarCondition? condition,
    DateTime? dateTime,
    String? note,
    List<String>? tags,
  }) {
    return BloodSugarRecordModel(
      id: id ?? this.id,
      valueMgDl: valueMgDl ?? this.valueMgDl,
      condition: condition ?? this.condition,
      dateTime: dateTime ?? this.dateTime,
      note: note ?? this.note,
      tags: tags ?? this.tags,
    );
  }
}
