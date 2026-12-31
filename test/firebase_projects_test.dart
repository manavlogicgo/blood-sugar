import 'dart:convert';
import 'dart:io';

import 'package:blood_sugar_tracker/constant/app_constant.dart';
import 'package:blood_sugar_tracker/services/firebase_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  const debugPackage = 'com.bloodsugar.tracker.blood_sugar_tracker';
  const livePackage = 'com.bloodsugar.diabetes.health';

  // Android starts Firebase from the JSON file; other values in Dart would make
  // Firebase.initializeApp fail.
  for (final (type, project, package) in [
    ('debug', 'blood-pressure-fd943', debugPackage),
    ('profile', 'blood-sugar-diabetes-app', livePackage),
    ('release', 'blood-sugar-diabetes-app', livePackage),
  ]) {
    test('$type builds use $project', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final json = jsonDecode(
        File('android/app/src/$type/google-services.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final info = json['project_info'] as Map;
      final client = (json['client'] as List).single as Map;
      final app = client['client_info'] as Map;
      final options = FirebaseService.optionsFor(debug: type == 'debug');
      expect(options.projectId, project);
      expect(info['project_id'], project);
      expect(info['project_number'], options.messagingSenderId);
      expect(info['storage_bucket'], options.storageBucket);
      expect(app['mobilesdk_app_id'], options.appId);
      expect(
        ((client['api_key'] as List).single as Map)['current_key'],
        options.apiKey,
      );
      expect((app['android_client_info'] as Map)['package_name'], package);
    });
  }

  test('Gradle builds the packages that Firebase knows', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('applicationId = "$livePackage"'));
    expect(gradle, contains('applicationId.set("$debugPackage")'));
    expect(appPackageName, livePackage);
    // It would be used for a build type without a file of its own.
    expect(File('android/app/google-services.json').existsSync(), isFalse);
  });

  test('a live build without a live Firebase app gets no test project', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(
      () => FirebaseService.optionsFor(debug: false),
      throwsUnsupportedError,
    );
  });
}
