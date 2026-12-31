import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Google's consent message (UMP), required in Europe and some US states.
/// No ad is requested before [gather] says so.
class ConsentService {
  ConsentService._();

  static bool _canRequestAds = false;
  static bool get canRequestAds => _canRequestAds;

  @visibleForTesting
  static set canRequestAds(bool value) => _canRequestAds = value;

  /// Settings must offer a way to change the answer when this is true.
  static final privacyOptionsRequired = ValueNotifier<bool>(false);

  static Future<void> gather() async {
    if (_canRequestAds) return;
    final info = ConsentInformation.instance;
    try {
      await _update().timeout(const Duration(seconds: 8));
      await _showFormIfRequired().timeout(const Duration(seconds: 60));
    } catch (e) {
      // The answer of an earlier launch below may still allow ads.
      debugPrint('[Consent] $e');
    }
    try {
      _canRequestAds = await info.canRequestAds();
      privacyOptionsRequired.value =
          await info.getPrivacyOptionsRequirementStatus() ==
              PrivacyOptionsRequirementStatus.required;
    } catch (e) {
      debugPrint('[Consent] status: $e');
    }
  }

  static Future<void> _update() {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      done.complete,
      (error) => done.completeError(error.message),
    );
    return done.future;
  }

  static Future<void> _showFormIfRequired() async {
    final done = Completer<void>();
    await ConsentForm.loadAndShowConsentFormIfRequired((error) {
      if (error != null) debugPrint('[Consent] form: ${error.message}');
      if (!done.isCompleted) done.complete();
    });
    await done.future;
  }

  static Future<void> showPrivacyOptions() =>
      ConsentForm.showPrivacyOptionsForm((error) {
        if (error != null) debugPrint('[Consent] form: ${error.message}');
      });
}
