import 'dart:io';

import 'package:blood_sugar_tracker/constant/app_assets.dart';
import 'package:blood_sugar_tracker/constant/app_constant.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_harness.dart';

void main() {
  tearDown(resetApp);

  test('the launcher shows the same name as the app', () {
    final name = appName.replaceAll('&', '&amp;');
    expect(
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
      contains('android:label="$name"'),
    );
    expect(
      File('ios/Runner/Info.plist').readAsStringSync(),
      contains('<string>$name</string>'),
    );
  });

  testWidgets('splash shows the logo and the untranslated name',
      (tester) async {
    await startApp(
      tester,
      {...homePrefs, 'selected_language_code': 'hi'},
      settle: false,
      beforeHome: () {
        final logo = tester.widget<Image>(find.byType(Image)).image;
        final file = (logo as ResizeImage).imageProvider as AssetImage;
        expect(file.assetName, AppAssets.logo);
        expect(find.text('Blood Sugar &\nDiabetes App'), findsOneWidget);
      },
    );
    await tester.pumpAndSettle();
    expect(shareTextWithLink(), contains(appName));
  });
}
