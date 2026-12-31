import 'package:blood_sugar_tracker/services/device_info_service.dart';
import 'package:blood_sugar_tracker/services/log_event_manager.dart';
import 'package:blood_sugar_tracker/utils/pref_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const info = {'cpu_cores': 8, 'ram_total_mb': 5600, 'network': 'wifi'};
  final sent = <(String, Map<String, dynamic>?)>[];

  setUp(() async {
    sent.clear();
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    SharedPreferences.setMockInitialValues({});
    await PrefService.init();
    LogEventManager.onEvent = (name, params) => sent.add((name, params));
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    LogEventManager.onEvent = null;
    binding.defaultBinaryMessenger
        .setMockMethodCallHandler(DeviceInfoService.channel, null);
  });

  void answer(Future<Object?> Function(MethodCall) handler) =>
      binding.defaultBinaryMessenger
          .setMockMethodCallHandler(DeviceInfoService.channel, handler);

  test('device_info is sent once per install', () async {
    answer((_) async => info);
    await DeviceInfoService.logOnce(ready: () => true);
    await DeviceInfoService.logOnce(ready: () => true);
    expect(sent, hasLength(1));
    expect(sent.single.$1, 'device_info');
    expect(sent.single.$2, info);
  });

  test('it is tried again when it could not be sent', () async {
    answer((_) async => info);
    await DeviceInfoService.logOnce(ready: () => false);
    answer((_) async => throw PlatformException(code: 'failed'));
    await DeviceInfoService.logOnce(ready: () => true);
    expect(sent, isEmpty);
    answer((_) async => info);
    await DeviceInfoService.logOnce(ready: () => true);
    expect(sent, hasLength(1));
  });
}
