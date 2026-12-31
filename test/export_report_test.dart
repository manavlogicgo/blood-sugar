import 'dart:convert';
import 'dart:io';

import 'package:blood_sugar_tracker/constant/app_constant.dart';
import 'package:blood_sugar_tracker/constant/app_strings.dart';
import 'package:blood_sugar_tracker/controllers/home/home_controller.dart';
import 'package:blood_sugar_tracker/controllers/tracker/tracker_controller.dart';
import 'package:blood_sugar_tracker/data/models/blood_sugar_record_model.dart';
import 'package:blood_sugar_tracker/localization/app_translations.dart';
import 'package:blood_sugar_tracker/services/log_event_manager.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'app_harness.dart';

const link =
    'https://play.google.com/store/apps/details?id=com.bloodsugar.diabetes.health';

final records = [
  BloodSugarRecordModel(
    id: '3',
    valueMgDl: 150,
    condition: SugarCondition.afterMeal1h,
    dateTime: DateTime(2026, 12, 31, 14, 5),
    note: 'Rice, "sweet"\ntea',
    tags: const ['Feel good', 'After coffee'],
  ),
  BloodSugarRecordModel(
    id: '2',
    valueMgDl: 60,
    condition: SugarCondition.fasting,
    dateTime: DateTime(2026, 12, 30, 7, 30),
    note: '=1+1',
  ),
  BloodSugarRecordModel(
    id: '1',
    valueMgDl: 90,
    condition: SugarCondition.defaultCondition,
    dateTime: DateTime(2026, 12, 1, 23, 59),
  ),
];

void main() {
  tearDown(resetApp);

  /// Taps Export and returns what was shared, with the text of the file.
  Future<(Map<Object?, Object?>, String)> export(
    WidgetTester tester,
    String language, {
    String unit = AppConstant.unitMgDl,
  }) async {
    final folder = Directory.systemTemp.createTempSync('report');
    addTearDown(() => folder.deleteSync(recursive: true));
    final messenger = tester.binding.defaultBinaryMessenger;
    const paths = MethodChannel('plugins.flutter.io/path_provider');
    const share = MethodChannel('dev.fluttercommunity.plus/share');
    messenger.setMockMethodCallHandler(paths, (_) async => folder.path);
    final shared = <Map<Object?, Object?>>[];
    messenger.setMockMethodCallHandler(share, (call) async {
      shared.add(call.arguments as Map<Object?, Object?>);
      return '';
    });
    addTearDown(() {
      messenger
        ..setMockMethodCallHandler(paths, null)
        ..setMockMethodCallHandler(share, null);
    });
    await startApp(tester, {
      ...homePrefs,
      'selected_language_code': language,
    });
    Get.find<TrackerController>()
      ..unit.value = unit
      ..records.assignAll(records);
    Get.find<HomeController>().changeTab(2);
    await tester.pumpAndSettle();
    final button = find.text(AppStrings.exportAsFile.tr);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      for (var i = 0; i < 3; i++) {
        await tester.tap(button);
      }
      for (var i = 0; i < 100 && shared.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    expect(shared, hasLength(1));
    final path = (shared.single['paths'] as List).single as String;
    final bytes = File(path).readAsBytesSync();
    expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
    return (shared.single, utf8.decode(bytes.sublist(3)));
  }

  testWidgets('the file has every detail of every record', (tester) async {
    final events = <String>[];
    final (shared, csv) = await export(tester, 'en');
    LogEventManager.onEvent = (name, _) => events.add(name);
    expect(
      (shared['paths'] as List).single,
      matches(r'Blood_Sugar_Report_\d{4}-\d\d-\d\d\.csv$'),
    );
    final lines = csv.split('\r\n');
    expect(lines[0], appName);
    expect(lines[1], 'Blood Sugar Report');
    expect(lines[2], matches(r'^Created,\d{4}-\d\d-\d\d,\d\d:\d\d$'));
    expect(lines.skip(3), [
      'Period,2026-12-01,2026-12-31',
      'Records,3',
      '',
      ',mg/dL,mmol/l',
      'Average,100.0,5.6',
      'Highest,150.0,8.3',
      'Lowest,60.0,3.3',
      '',
      'Status,Records,%',
      'Low,1,33.3%',
      'Normal,1,33.3%',
      'Pre-diabetes,1,33.3%',
      'Diabetes,0,0.0%',
      '',
      'No.,Date,Day,Time,mg/dL,mmol/l,Condition,Status,'
          'Normal range (mg/dL),Badges,Note',
      '1,2026-12-31,Thu,14:05,150.0,8.3,After a meal (1h),Pre-diabetes,'
          '72 ~ 140,"Feel good, After coffee","Rice, ""sweet""\ntea"',
      "2,2026-12-30,Wed,07:30,60.0,3.3,Fasting,Low,72 ~ 99,,'=1+1",
      '3,2026-12-01,Tue,23:59,90.0,5.0,Default,Normal,72 ~ 99,,',
      '',
      'Made with $appName',
      link,
      '',
    ]);

    // What is sent with the file.
    expect(shared['subject'], 'Blood Sugar Report');
    expect(shared['text'], contains(appName));
    expect(shared['text'], endsWith('\n$link'));
    expect(shared['text'], isNot(contains('150')));
  });

  testWidgets('in Hindi and mmol/L', (tester) async {
    final (shared, csv) =
        await export(tester, 'hi', unit: AppConstant.unitMmol);
    expect(csv, contains('ब्लड शुगर रिपोर्ट'));
    expect(csv, contains('(mmol/l)'));
    expect(csv, contains(',4.0 ~ 5.5,'));
    expect(shared['text'], contains('ऐप'));
    expect(shared['text'], endsWith('\n$link'));
  });

  test('the text with the file is right in every language', () {
    for (final MapEntry(key: language, value: texts)
        in AppTranslations().keys.entries) {
      final text = texts[AppStrings.exportShareText]!;
      expect(text, contains('@app'), reason: language);
      expect(text.split('\n\n'), hasLength(3), reason: language);
      expect(texts[AppStrings.madeWith], contains('@app'), reason: language);
    }
  });
}
