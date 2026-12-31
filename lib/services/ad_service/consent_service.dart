import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../constant/app_constant.dart';
import 'ads_logger.dart';

/// Google's consent message (UMP), required in Europe and some US states. The
/// message itself is made in AdMob under "Privacy & messaging".
///
/// Splash calls [gather] before the first ad. No ad is requested before it
/// says so.
class ConsentService {
  ConsentService._();

  static bool _canRequestAds = false;
  static bool get canRequestAds => _canRequestAds;

  @visibleForTesting
  static set canRequestAds(bool value) => _canRequestAds = value;

  /// Settings must offer a way to change the answer when this is true.
  static final privacyOptionsRequired = ValueNotifier<bool>(false);

  /// See [consentTestDeviceIds].
  @visibleForTesting
  static List<String> testDeviceIds = consentTestDeviceIds;

  static bool get _isTest => kDebugMode && testDeviceIds.isNotEmpty;

  static const _channel = MethodChannel('blood_sugar_tracker/consent');

  /// Whether data for ads may go to partners such as Meta. No while the user
  /// still has to be asked.
  static Future<bool> allowsAdPartners() async {
    try {
      final status = await ConsentInformation.instance.getConsentStatus();
      return switch (status) {
        ConsentStatus.notRequired => true,
        // Answered, but the answer can also be no.
        ConsentStatus.obtained =>
          await _channel.invokeMethod<bool>('allowsAdPartners') ?? false,
        _ => false,
      };
    } catch (e) {
      debugPrint('[Consent] partners: $e');
      return false;
    }
  }

  /// Asks for consent where the law needs it. Completes when the user has
  /// answered, or soon after when there is nothing to ask or no internet.
  static Future<void> gather() async {
    if (_canRequestAds) return;
    try {
      if (_isTest) await ConsentInformation.instance.reset();
      await _update().timeout(const Duration(seconds: 8));
      final form = await _loadFormIfRequired().timeout(
        const Duration(seconds: 10),
      );
      // No time limit: nothing may open over a message that is being read.
      if (form != null) await _show(form);
    } catch (e) {
      // The answer of an earlier launch may still allow ads.
      debugPrint('[Consent] $e');
    }
    await _readAnswer();
  }

  static Future<void> _readAnswer() async {
    final info = ConsentInformation.instance;
    try {
      _canRequestAds = await info.canRequestAds();
      privacyOptionsRequired.value =
          await info.getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required;
      AdsLogger.log('Consent: ads allowed: $_canRequestAds');
    } catch (e) {
      debugPrint('[Consent] status: $e');
    }
  }

  static Future<void> _update() {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(
        consentDebugSettings: _isTest
            ? ConsentDebugSettings(
                debugGeography: DebugGeography.debugGeographyEea,
                testIdentifiers: testDeviceIds,
              )
            : null,
      ),
      done.complete,
      (error) => done.completeError(error.message),
    );
    return done.future;
  }

  static Future<ConsentForm?> _loadFormIfRequired() async {
    final status = await ConsentInformation.instance.getConsentStatus();
    if (status != ConsentStatus.required) return null;
    final done = Completer<ConsentForm>();
    ConsentForm.loadConsentForm(
      done.complete,
      (error) => done.completeError(error.message),
    );
    return done.future;
  }

  static Future<void> _show(ConsentForm form) {
    final done = Completer<void>();
    form.show((error) {
      if (error != null) debugPrint('[Consent] form: ${error.message}');
      done.complete();
    });
    return done.future;
  }

  /// Lets the user change the answer. Completes when the form is closed.
  static Future<void> showPrivacyOptions() async {
    await ConsentForm.showPrivacyOptionsForm((error) {
      if (error != null) debugPrint('[Consent] form: ${error.message}');
    });
    await _readAnswer();
  }
}
