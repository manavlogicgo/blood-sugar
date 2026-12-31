import 'dart:async';

import 'package:blood_sugar_tracker/constant/app_constant.dart';
import 'package:blood_sugar_tracker/controllers/home/home_controller.dart';
import 'package:blood_sugar_tracker/localization/app_translations.dart';
import 'package:blood_sugar_tracker/constant/app_strings.dart';
import 'package:blood_sugar_tracker/services/log_event_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'app_harness.dart';

const link =
    'https://play.google.com/store/apps/details?id=com.bloodsugar.diabetes.health';

void main() {
  tearDown(resetApp);

  testWidgets('one sheet however often it is tapped, with text and link',
      (tester) async {
    const channel = MethodChannel('dev.fluttercommunity.plus/share');
    final calls = <MethodCall>[];
    var closed = Completer<Object?>();
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) {
      calls.add(call);
      return closed.future;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await startApp(tester, homePrefs);
    final events = <String>[];
    LogEventManager.onEvent = (name, _) => events.add(name);
    Get.find<HomeController>().changeTab(2);
    await tester.pumpAndSettle();
    final share = find.text(AppStrings.shareWithFriends.tr);
    await tester.ensureVisible(share);
    await tester.pumpAndSettle();
    Future<void> tap() async {
      await tester.tap(share);
      await tester.pump();
    }

    for (var i = 0; i < 5; i++) {
      await tap();
    }
    expect(calls, hasLength(1));
    expect(events.where((e) => e == 'settings_share_click'), hasLength(1));
    final text = (calls.single.arguments as Map)['text'] as String;
    expect(text, contains(appName));
    expect(text, endsWith('\n$link'));

    // Closed: it opens again.
    closed.complete('');
    await tester.pumpAndSettle();
    closed = Completer();
    await tap();
    expect(calls, hasLength(2));

    // A phone that does not tell that it was closed.
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    await tap();
    expect(calls, hasLength(3));
    closed.complete('');
    await tester.pumpAndSettle();
  });

  test('every language names the app and leads to the link', () {
    for (final MapEntry(key: language, value: texts)
        in AppTranslations().keys.entries) {
      final text = texts[AppStrings.shareText]!;
      expect(text, contains('@app'), reason: language);
      expect(text.split('\n\n'), hasLength(3), reason: language);
    }
    expect(appShareLink, link);
  });
}
