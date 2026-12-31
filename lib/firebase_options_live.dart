import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;

/// The live Firebase project, for every build that is not a debug build. The
/// test project is in `firebase_options.dart`.
///
/// Must match `android/app/src/release/google-services.json`: Android starts
/// Firebase from that file before Dart does.
class LiveFirebaseOptions {
  LiveFirebaseOptions._();

  static FirebaseOptions get currentPlatform => switch (defaultTargetPlatform) {
        TargetPlatform.android => android,
        // Without Firebase rather than with test data in a live app.
        _ => throw UnsupportedError('No live Firebase app for this platform'),
      };

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDE2jbjEZgL_vPhw6nhKJgDiwmg1xZNvYY',
    appId: '1:4660675719:android:fdd517d8ad968657e6a422',
    messagingSenderId: '4660675719',
    projectId: 'blood-sugar-diabetes-app',
    storageBucket: 'blood-sugar-diabetes-app.firebasestorage.app',
  );
}
