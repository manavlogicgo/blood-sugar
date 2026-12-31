import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../constant/app_constant.dart';
import '../constant/app_strings.dart';
import '../data/models/blood_sugar_record_model.dart';
import '../data/models/target_range_model.dart';
import '../ui/record/notes_tag_sheet.dart';
import 'app_date.dart';

/// Every record as a CSV file for Excel or Google Sheets, in the language of
/// the app: a summary first, then one row for each record.
class RecordsReport {
  RecordsReport({
    required this.records,
    required this.rangeFor,
    required this.unit,
    required this.now,
  });

  /// At least one, newest first.
  final List<BloodSugarRecordModel> records;
  final TargetRangeModel Function(SugarCondition condition) rangeFor;

  /// The unit of the app, for the normal range.
  final String unit;
  final DateTime now;

  static final _date = DateFormat('yyyy-MM-dd');
  static final _time = DateFormat('HH:mm');

  String get fileName => 'Blood_Sugar_Report_${_date.format(now)}.csv';

  String build() {
    // Without the mark at the start Excel breaks letters such as é or ह.
    return '\uFEFF${_rows().map((row) => row.map(_cell).join(',')).join('\r\n')}\r\n';
  }

  Iterable<List<String>> _rows() sync* {
    final values = [for (final record in records) record.valueMgDl]..sort();
    final average = values.reduce((a, b) => a + b) / values.length;
    final byStatus = <BloodSugarStatus, int>{};
    for (final record in records) {
      final status = _statusOf(record);
      byStatus[status] = (byStatus[status] ?? 0) + 1;
    }
    final dates = [for (final record in records) record.dateTime]..sort();

    yield [appName];
    yield [AppStrings.reportTitle.tr];
    yield [
      AppStrings.reportCreated.tr,
      _date.format(now),
      _time.format(now),
    ];
    yield [
      AppStrings.reportPeriod.tr,
      _date.format(dates.first),
      _date.format(dates.last),
    ];
    yield [AppStrings.records.tr, '${records.length}'];
    yield [];
    yield ['', AppConstant.unitMgDl, AppConstant.unitMmol];
    yield [AppStrings.average.tr, ..._inBothUnits(average)];
    yield [AppStrings.highest.tr, ..._inBothUnits(values.last)];
    yield [AppStrings.lowest.tr, ..._inBothUnits(values.first)];
    yield [];
    yield [AppStrings.status.tr, AppStrings.records.tr, '%'];
    for (final status in BloodSugarStatus.values) {
      final count = byStatus[status] ?? 0;
      yield [
        status.labelKey.tr,
        '$count',
        '${(count * 100 / records.length).toStringAsFixed(1)}%',
      ];
    }
    yield [];

    yield [
      AppStrings.reportNumber.tr,
      AppStrings.date.tr,
      AppStrings.weekday.tr,
      AppStrings.time.tr,
      AppConstant.unitMgDl,
      AppConstant.unitMmol,
      AppStrings.condition.tr,
      AppStrings.status.tr,
      '${AppStrings.normalRange.tr} ($unit)',
      AppStrings.badges.tr,
      AppStrings.note.tr,
    ];
    for (final (index, record) in records.indexed) {
      yield [
        '${index + 1}',
        _date.format(record.dateTime),
        AppDate.weekday.format(record.dateTime),
        _time.format(record.dateTime),
        ..._inBothUnits(record.valueMgDl),
        record.condition.labelKey.tr,
        _statusOf(record).labelKey.tr,
        rangeFor(record.condition).normalLabel(unit),
        record.tags.map(noteTagLabel).join(', '),
        record.note.trim(),
      ];
    }
    yield [];
    yield [AppStrings.madeWith.trParams({'app': appName})];
    yield [appShareLink];
  }

  /// The same as on the screens of the app.
  BloodSugarStatus _statusOf(BloodSugarRecordModel record) =>
      rangeFor(record.condition).classify(record.valueMgDl);

  static List<String> _inBothUnits(double mgDl) => [
        mgDl.toStringAsFixed(1),
        (mgDl / AppConstant.mmolToMgDlFactor).toStringAsFixed(1),
      ];

  static String _cell(String text) {
    // Excel would run a note such as "=1+1" as a formula.
    final safe = text.startsWith(RegExp(r'[=+\-@\t]')) ? "'$text" : text;
    return safe.contains(RegExp('[",\r\n]'))
        ? '"${safe.replaceAll('"', '""')}"'
        : safe;
  }
}
