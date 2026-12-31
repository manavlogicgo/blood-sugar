import 'dart:io';

import 'package:blood_sugar_tracker/services/log_event_manager.dart';
import 'package:blood_sugar_tracker/services/push_notification_service.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final messenger = TestWidgetsFlutterBinding.ensureInitialized()
      .defaultBinaryMessenger;
  const channel = PushNotificationService.channel;

  test('a message is also shown while the app is open', () async {
    final shown = <Object?>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      shown.add(call.arguments);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await PushNotificationService.showWhileOpen(
      const RemoteMessage(
        notification: RemoteNotification(title: 'Hello', body: 'Text'),
      ),
    );
    // Only data: nothing to show.
    await PushNotificationService.showWhileOpen(const RemoteMessage());
    expect(shown, [
      {'title': 'Hello', 'body': 'Text'},
    ]);
  });

  for (final started in [true, false]) {
    test('a tap on such a message is logged once (started the app: $started)',
        () async {
      final events = <String>[];
      LogEventManager.onEvent = (name, _) => events.add(name);
      messenger.setMockMethodCallHandler(
        channel,
        (call) async => call.method == 'takeTap' ? started : null,
      );
      addTearDown(() {
        LogEventManager.onEvent = null;
        channel.setMethodCallHandler(null);
        messenger.setMockMethodCallHandler(channel, null);
      });
      await PushNotificationService.listenForOwnTaps();
      expect(events, [if (started) 'push_notif_tap']);
      events.clear();
      // While the app is running.
      await messenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(const MethodCall('onTap')),
        (_) {},
      );
      expect(events, ['push_notif_tap']);
    });
  }

  test('Firebase and the app use the same channel and icon', () {
    const main = 'android/app/src/main';
    final manifest = File('$main/AndroidManifest.xml').readAsStringSync();
    final activity = File(
      '$main/kotlin/com/bloodsugar/tracker/blood_sugar_tracker/MainActivity.kt',
    ).readAsStringSync();
    expect(manifest, contains('android:value="general"'));
    expect(activity, contains('NOTIFICATION_CHANNEL = "general"'));
    expect(manifest, contains('@drawable/ic_notification'));
    expect(File('$main/res/drawable/ic_notification.xml').existsSync(), isTrue);
  });
}
