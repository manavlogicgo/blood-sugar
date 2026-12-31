import 'package:blood_sugar_tracker/services/ad_service/ad_format.dart';
import 'package:blood_sugar_tracker/services/ad_service/ad_services.dart';
import 'package:blood_sugar_tracker/services/log_event_manager.dart';
import 'package:blood_sugar_tracker/services/marketing/meta_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ads_test.dart' show FakeAdsSdk;
import 'app_harness.dart';
import 'consent_test.dart' show FakeConsentSdk;

void main() {
  tearDown(resetApp);

  /// The calls of the Meta SDK.
  List<MethodCall> listen(WidgetTester tester, {bool allowed = true}) {
    final calls = <MethodCall>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    const meta = MethodChannel('flutter.oddbit.id/facebook_app_events');
    const consent = MethodChannel('blood_sugar_tracker/consent');
    messenger.setMockMethodCallHandler(meta, (call) async {
      calls.add(call);
      return null;
    });
    messenger.setMockMethodCallHandler(consent, (_) async => allowed);
    addTearDown(() {
      messenger.setMockMethodCallHandler(meta, null);
      messenger.setMockMethodCallHandler(consent, null);
    });
    return calls;
  }

  void purchase(double amount) => MetaService.logPurchase(
        planId: 'yearly_pro',
        amount: amount,
        regularPrice: 19.99,
        currency: 'USD',
      );

  testWidgets('install, app open, ad revenue, trial and purchase',
      (tester) async {
    final calls = listen(tester);
    FakeAdsSdk(tester);
    FakeConsentSdk(tester, status: FakeConsentSdk.notRequired);
    // Meta does not depend on ads being on.
    await startApp(tester, homePrefs);
    expect(
      calls.map((c) => c.method),
      ['initializeSdk', 'activateApp', 'logEvent'],
    );
    expect(calls.last.arguments['name'], 'fb_mobile_activate_app');

    calls.clear();
    LogEventManager.logPaidAdEvent(
      'record_save_ad',
      AdFormat.interstitial,
      InterstitialAdFake(),
      revenue: 0.12,
      precision: PrecisionType.precise,
      currency: 'USD',
    );
    purchase(0);
    purchase(19.99);
    await tester.pump();
    expect(calls, hasLength(3));
    expect(calls[0].arguments, {
      'name': 'AdImpression',
      '_valueToSum': 0.12,
      'parameters': {
        'fb_ad_type': AdFormat.interstitial.label,
        'fb_currency': 'USD',
        'ad_screen_name': 'record_save_ad',
        'ad_unit_id': 'unit',
        'ad_platform': 'Admob',
        'network': 'unknown',
        'ad_source': 'unknown',
        'value': 0.12,
      },
    });
    expect(calls[1].arguments, {
      'name': 'StartTrial',
      '_valueToSum': 19.99,
      'parameters': {
        'plan_id': 'yearly_pro',
        'source': 'BloodSugar_InApp_Purchase',
        'fb_currency': 'USD',
        'fb_order_id': 'yearly_pro',
      },
    });
    expect(calls[2].method, 'logPurchase');
    expect(calls[2].arguments, {
      'amount': 19.99,
      'currency': 'USD',
      'parameters': {
        'plan_id': 'yearly_pro',
        'source': 'BloodSugar_InApp_Purchase',
      },
    });
  });

  for (final allowed in [true, false]) {
    testWidgets('Europe: nothing before the answer, then as the user said '
        '($allowed)', (tester) async {
      final calls = listen(tester, allowed: allowed);
      FakeAdsSdk(tester);
      final consent = FakeConsentSdk(tester, status: FakeConsentSdk.required);
      await startApp(tester, homePrefs, settle: false);
      await tester.pump(const Duration(seconds: 5));
      purchase(19.99);
      expect(calls, isEmpty);
      consent.formClosed.complete();
      await tester.pumpAndSettle();
      purchase(19.99);
      await tester.pump();
      expect(calls.map((c) => c.method), [
        if (allowed) ...[
          'initializeSdk',
          'activateApp',
          'logEvent',
          // The one from before the answer, and the one after it.
          'logPurchase',
          'logPurchase',
        ],
      ]);
    });
  }

  testWidgets('consent taken back in Settings stops the events',
      (tester) async {
    final calls = listen(tester);
    FakeAdsSdk(tester);
    final consent = FakeConsentSdk(tester, status: FakeConsentSdk.notRequired);
    await startApp(tester, homePrefs);
    calls.clear();
    consent.status = FakeConsentSdk.required;
    await ADService.showPrivacyOptions();
    await tester.pump();
    purchase(19.99);
    await tester.pump();
    expect(calls, isEmpty);
  });
}

class InterstitialAdFake extends Fake implements Ad {
  @override
  String get adUnitId => 'unit';

  @override
  ResponseInfo? get responseInfo => null;
}
