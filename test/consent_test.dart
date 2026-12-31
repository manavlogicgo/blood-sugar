import 'dart:async';

import 'package:blood_sugar_tracker/routes/app_routes.dart';
import 'package:blood_sugar_tracker/services/ad_service/ad_services.dart';
import 'package:blood_sugar_tracker/services/ad_service/consent_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
// The consent SDK is replaced at its channel, which is not public.
// ignore: implementation_imports
import 'package:google_mobile_ads/src/ump/consent_form_impl.dart';
// ignore: implementation_imports
import 'package:google_mobile_ads/src/ump/user_messaging_codec.dart';

import 'ads_test.dart' show FakeAdsSdk, adsConfig;
import 'app_harness.dart';

/// Stands in for Google's consent SDK on Android.
class FakeConsentSdk {
  FakeConsentSdk(
    WidgetTester tester, {
    required this.status,
    this.online = true,
  }) {
    final channel = MethodChannel(
      'plugins.flutter.io/google_mobile_ads/ump',
      StandardMethodCodec(UserMessagingCodec()),
    );
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, _onCall);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    // FakeAdsSdk allows ads by itself.
    ConsentService.canRequestAds = false;
  }

  static const notRequired = 1, required = 2, obtained = 3;

  int status;
  final bool online;
  bool allowsAds = true;
  final calls = <String>[];
  ConsentRequestParameters? params;
  final formClosed = Completer<void>();

  Future<Object?> _onCall(MethodCall call) async {
    final name = call.method.split('#').last;
    calls.add(name);
    switch (name) {
      case 'requestConsentInfoUpdate':
        params = (call.arguments as Map)['params'] as ConsentRequestParameters;
        if (!online) throw PlatformException(code: '2', message: 'offline');
      case 'getConsentStatus':
        return status;
      case 'loadConsentForm':
        return ConsentFormImpl(1);
      case 'show':
        await formClosed.future;
        status = obtained;
      case 'canRequestAds':
        return allowsAds && status != required;
      case 'getPrivacyOptionsRequirementStatus':
        return status == notRequired ? 0 : 1;
    }
    return null;
  }
}

void main() {
  tearDown(resetApp);

  final splashAd = adsConfig({
    'splash_start': {
      'adsType': 'interstitial',
      'ad_unit_list': ['splash'],
    },
  });

  Future<void> openSplash(WidgetTester tester, FakeAdsSdk ads) async {
    await startApp(
      tester,
      {...homePrefs, 'app_open_count': 5},
      remoteConfig: splashAd,
      settle: false,
    );
    // Splash first waits for the install source and Remote Config.
    await tester.pump(const Duration(seconds: 4));
    await ads.pump();
  }

  testWidgets('in Europe the splash ad waits for the answer', (tester) async {
    final ads = FakeAdsSdk(tester);
    final consent = FakeConsentSdk(tester, status: FakeConsentSdk.required);
    await openSplash(tester, ads);
    expect(consent.calls, contains('show'));
    expect(consent.params?.consentDebugSettings, isNull);

    // Reading takes as long as it takes.
    await tester.pump(const Duration(minutes: 5));
    await ads.pump();
    expect(ads.requested, isEmpty);
    expect(Get.currentRoute, AppRoutes.splash);

    consent.formClosed.complete();
    await ads.pump();
    expect(ads.requested, ['splash']);
    expect(Get.currentRoute, AppRoutes.splash);
    await ads.closeAd();
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.home);
    expect(ConsentService.privacyOptionsRequired.value, isTrue);
  });

  testWidgets('elsewhere there is no message', (tester) async {
    final ads = FakeAdsSdk(tester);
    final consent = FakeConsentSdk(tester, status: FakeConsentSdk.notRequired);
    await openSplash(tester, ads);
    expect(consent.calls, isNot(contains('show')));
    expect(consent.calls, isNot(contains('reset')));
    expect(ads.requested, ['splash']);
    await ads.closeAd();
    await tester.pumpAndSettle();
    expect(ConsentService.privacyOptionsRequired.value, isFalse);
  });

  testWidgets('answered before: not asked again, also offline', (tester) async {
    final ads = FakeAdsSdk(tester);
    final consent = FakeConsentSdk(
      tester,
      status: FakeConsentSdk.obtained,
      online: false,
    );
    await openSplash(tester, ads);
    expect(consent.calls, isNot(contains('show')));
    expect(ads.requested, ['splash']);
    await ads.closeAd();
    await tester.pumpAndSettle();
  });

  testWidgets('without permission no ad, and Settings can still allow them', (
    tester,
  ) async {
    final ads = FakeAdsSdk(tester);
    final consent = FakeConsentSdk(tester, status: FakeConsentSdk.required)
      ..allowsAds = false;
    consent.formClosed.complete();
    await openSplash(tester, ads);
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.home);
    expect(ads.requested, isEmpty);
    expect(ADService.canShowAds, isFalse);

    consent.allowsAds = true;
    await ADService.showPrivacyOptions();
    expect(consent.calls, contains('showPrivacyOptionsForm'));
    expect(ADService.canShowAds, isTrue);
  });

  testWidgets('a test phone gets the message as if in Europe', (tester) async {
    final ads = FakeAdsSdk(tester);
    final consent = FakeConsentSdk(tester, status: FakeConsentSdk.required);
    ConsentService.testDeviceIds = const ['PHONE'];
    consent.formClosed.complete();
    await openSplash(tester, ads);
    expect(consent.calls.first, 'reset');
    final debug = consent.params!.consentDebugSettings!;
    expect(debug.debugGeography, DebugGeography.debugGeographyEea);
    expect(debug.testIdentifiers, ['PHONE']);
    await ads.closeAd();
    await tester.pumpAndSettle();
  });
}
