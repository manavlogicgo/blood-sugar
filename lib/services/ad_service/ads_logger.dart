import 'package:flutter/foundation.dart';

class AdsLogger {
  AdsLogger._();

  static void log(String message, {String tag = 'AD'}) {
    if (kDebugMode) {
      debugPrint('[$tag] $message');
    }
  }
}
