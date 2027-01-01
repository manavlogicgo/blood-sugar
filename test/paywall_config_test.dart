import 'dart:convert';

import 'package:blood_sugar_tracker/constant/app_strings.dart';
import 'package:blood_sugar_tracker/controllers/premium/premium_controller.dart';
import 'package:blood_sugar_tracker/data/models/language_model.dart';
import 'package:blood_sugar_tracker/data/models/paywall_config_model.dart';
import 'package:blood_sugar_tracker/data/models/premium_plan_model.dart';
import 'package:blood_sugar_tracker/localization/app_translations.dart';
import 'package:blood_sugar_tracker/routes/app_routes.dart';
import 'package:blood_sugar_tracker/services/premium/purchase_service.dart';
import 'package:blood_sugar_tracker/services/remote_config_service.dart';
import 'package:blood_sugar_tracker/ui/premium/paywall_screen.dart';
import 'package:blood_sugar_tracker/ui/premium/paywall_texts.dart';
import 'package:blood_sugar_tracker/ui/premium/premium_offer_dialog.dart';
import 'package:blood_sugar_tracker/utils/app_sheet.dart';
import 'package:blood_sugar_tracker/services/log_event_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import 'app_harness.dart';
import 'fake_purchase_service.dart';
import 'published_config.dart';

PricingPhaseWrapper phase(
  String price,
  int micros,
  String period, {
  int cycles = 0,
}) => PricingPhaseWrapper(
  billingCycleCount: cycles,
  billingPeriod: period,
  formattedPrice: price,
  priceAmountMicros: micros,
  priceCurrencyCode: 'USD',
  recurrenceMode: cycles == 0
      ? RecurrenceMode.infiniteRecurring
      : RecurrenceMode.finiteRecurring,
);

/// What Google Play answers for a weekly plan with [offers] in front of it.
PremiumPlanModel weekly(
  Map<String, List<PricingPhaseWrapper>> offers, {
  String id = 'weekly_pro',
}) {
  final normal = phase(r'$1.49', 1490000, 'P1W');
  final details = ProductDetailsWrapper(
    description: '',
    name: '',
    title: '',
    productId: id,
    productType: ProductType.subs,
    subscriptionOfferDetails: [
      for (final MapEntry(key: offerId, value: phases) in offers.entries)
        SubscriptionOfferDetailsWrapper(
          basePlanId: 'weekly',
          offerId: offerId,
          offerTags: const [],
          offerIdToken: 'token-$offerId',
          pricingPhases: [...phases, normal],
        ),
      SubscriptionOfferDetailsWrapper(
        basePlanId: 'weekly',
        offerTags: const [],
        offerIdToken: 'token-base',
        pricingPhases: [normal],
      ),
    ],
  );
  return PurchaseService.planOf(
    id,
    GooglePlayProductDetails.fromProductDetails(details),
  )!;
}

String? tokenOf(PremiumPlanModel plan) =>
    (plan.product as GooglePlayProductDetails).offerToken;

FakePurchaseService store(PremiumController premium) =>
    premium.service as FakePurchaseService;

void main() {
  tearDown(resetApp);

  Map<String, String> config(Map<String, dynamic> paywall) => {
    ...noPaywallBeforeHome,
    paywallKey: jsonEncode(paywall),
  };

  Future<void> openPaywall(WidgetTester tester) async {
    Get.toNamed(AppRoutes.paywall);
    await tester.pumpAndSettle();
  }

  Iterable<String> titlesInOrder(WidgetTester tester, List<String> titles) {
    final found = titles.where((t) => find.text(t).evaluate().isNotEmpty);
    return found.toList()..sort(
      (a, b) => tester
          .getTopLeft(find.text(a).last)
          .dy
          .compareTo(tester.getTopLeft(find.text(b).last).dy),
    );
  }

  const all = ['Yearly', 'Weekly', 'Monthly', 'Lifetime'];

  test('billing periods of Google Play', () {
    expect(PlanPeriod.parse('P1W'), const PlanPeriod(1, PeriodUnit.week));
    expect(
      PlanPeriod.parse('P1M', cycles: 3),
      const PlanPeriod(3, PeriodUnit.month),
    );
    expect(PlanPeriod.parse('P4W2D'), const PlanPeriod(30, PeriodUnit.day));
    expect(PlanPeriod.parse('P'), isNull);
    expect(PlanPeriod.parse('nonsense'), isNull);
  });

  test('trial, intro and plain price come from Google Play', () {
    final plain = weekly({});
    expect((plain.trialDays, plain.intro), (0, null));
    expect((plain.price, plain.firstPayment), (r'$1.49', 1.49));
    expect(tokenOf(plain), 'token-base');

    final intro = weekly({
      'intro': [phase(r'$0.49', 490000, 'P3D', cycles: 1)],
    });
    expect(intro.intro?.price, r'$0.49');
    expect(intro.intro?.period, const PlanPeriod(3, PeriodUnit.day));
    expect((intro.price, intro.firstPayment), (r'$1.49', 0.49));
    expect(tokenOf(intro), 'token-intro');

    final trial = weekly({
      'intro': [phase(r'$0.49', 490000, 'P3D', cycles: 1)],
      'trial': [phase('Free', 0, 'P1W', cycles: 1)],
    });
    expect((trial.trialDays, trial.firstPayment), (7, 0));
    expect(tokenOf(trial), 'token-trial');

    // Two steps cannot be explained on the card, so they are not sold.
    final both = weekly({
      'both': [
        phase('Free', 0, 'P1W', cycles: 1),
        phase(r'$0.49', 490000, 'P1W', cycles: 1),
      ],
    });
    expect(tokenOf(both), 'token-base');
  });

  testWidgets('card texts follow the offer, and changed texts win', (
    tester,
  ) async {
    await startApp(tester, homePrefs);
    PlanCardTexts card(PremiumPlanModel plan, [Map<String, dynamic>? json]) {
      final item = PaywallConfig.fromJson(
        json == null
            ? published(paywallKey)
            : {
                'plans': [json],
              },
      ).main.plans.firstWhere((plan) => plan.planId == 'weekly');
      return PlanCardTexts(item, plan);
    }

    final trial = card(
      weekly({
        'trial': [phase('Free', 0, 'P3D', cycles: 1)],
      }),
    );
    expect(trial.price, r'$1.49');
    expect(trial.priceNote, '/week after trial');
    expect(trial.description, r'3 days free, then $1.49/week');

    PlanCardTexts intro(String period, int cycles) => card(
      weekly({
        'intro': [phase(r'$0.49', 490000, period, cycles: cycles)],
      }),
    );
    expect(intro('P3D', 1).price, r'$0.49');
    expect(intro('P3D', 1).description, r'Try for $0.49, then $1.49/week');
    expect(intro('P3D', 1).priceNote, '/3 days');
    expect(intro('P1W', 1).priceNote, '/1st week');
    expect(intro('P1M', 3).priceNote, '/first 3 months');

    final changed = card(weekly({}), {
      'plan_id': 'weekly',
      'plan_title': 'Try it',
      'pricing_subtext': ' each {period}',
      'show_badge': true,
      'badge_text': 'HOT',
    });
    expect(changed.title, 'Try it');
    expect(changed.priceNote, 'each week');
    expect(changed.badge, 'HOT');
  });

  test('published plans have every text', () {
    final json = published(paywallKey);
    final offer = published(offerKey);
    final viewAll = json['view_all'] as Map<String, dynamic>;
    void check(Map<String, dynamic> json, List<String> keys) {
      for (final key in keys) {
        expect(json[key], isNotEmpty, reason: '$key of ${json['plan_id']}');
      }
    }

    check(json, [
      for (final name in ['restore', 'terms', 'privacy', 'cta_button'])
        '${name}_text',
      'screen_title',
      'screen_subtitle',
      'benefits',
    ]);
    check(viewAll, [
      for (final name in ['button', 'restore', 'terms', 'privacy', 'close'])
        '${name}_text',
      'sheet_title',
      'sheet_subtitle',
    ]);
    check(offer, [
      for (final name in ['badge', 'timer', 'close']) '${name}_text',
      'title_highlight',
      'title',
      'subtitle',
      'features',
    ]);
    for (final item in [
      ...json['plans'] as List,
      ...viewAll['view_all_plans'] as List,
      offer['plan'],
    ]) {
      final plan = item as Map<String, dynamic>;
      check(plan, [
        'product_id',
        'plan_title',
        'plan_subtitle',
        'footer_text',
        'cta_button_text',
        if (plan['plan_id'] != 'lifetime')
          for (final start in ['', 'trial_', 'intro_']) ...[
            '${start}plan_subtitle',
            '${start}pricing_subtext',
          ],
      ]);
    }
  });

  for (final language in LanguageModel.supported) {
    testWidgets('paywall and offer stay English in ${language.englishName}', (
      tester,
    ) async {
      void expectEnglish(Type screen) {
        final texts = tester
            .widgetList<RichText>(
              find.descendant(
                of: find.byType(screen),
                matching: find.byType(RichText),
              ),
            )
            .where((text) => text.text.style?.fontFamily != 'MaterialIcons')
            .map((text) => text.text.toPlainText());
        expect(texts, isNotEmpty);
        final english = AppTranslations.textsOf('en').values.toSet();
        final foreign = AppTranslations.textsOf(language.code).values.toSet()
          ..removeAll(english);
        for (final text in texts) {
          expect(foreign, isNot(contains(text)));
          expect(text, matches(RegExp(r'^[\x00-\x7F\u2060]*$')));
        }
      }

      await startApp(
        tester,
        {...homePrefs, 'selected_language_code': language.code},
        remoteConfig: {
          'organic_paywall_flow_v1_0_1': jsonEncode({
            'onboarding_flow': {'enabled': false},
            'reopen_flow': {'enabled': false},
            'inapp_flow': {
              'close_button_delay_seconds': 0,
              'open_special_offer_on_close': true,
            },
          }),
        },
      );
      expect(Get.locale?.languageCode, language.code);
      await openPaywall(tester);
      expectEnglish(PaywallScreen);
      await tester.tap(find.text('View all plans'));
      await tester.pumpAndSettle();
      expectEnglish(AppSheet);
      await tester.tap(find.byTooltip('Close').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expectEnglish(PremiumOfferDialog);
      await tester.tap(find.text('Maybe Later'));
      await tester.pumpAndSettle();
    });
  }

  testWidgets('published plans, their order, and the View all sheet', (
    tester,
  ) async {
    await startApp(
      tester,
      homePrefs,
      remoteConfig: config(published(paywallKey)),
    );
    await openPaywall(tester);
    expect(titlesInOrder(tester, all), ['Yearly', 'Weekly', 'Monthly']);
    expect(find.text('SAVE 44%'), findsOneWidget);
    final premium = Get.find<PremiumController>();
    expect(premium.selectedId.value, 'yearly_pro');

    // Only the selected plan has its subtitle, right above the button.
    final button = tester.getTopLeft(find.text('Continue')).dy;
    final yearly = find.textContaining('per month');
    expect(button - tester.getBottomLeft(yearly).dy, inInclusiveRange(0, 40));
    expect(find.text('Billed every week'), findsNothing);
    await tester.tap(find.text('Weekly'));
    await tester.pumpAndSettle();
    expect(find.text('Billed every week'), findsOneWidget);
    expect(yearly, findsNothing);
    await tester.tap(find.text('Yearly'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('View all plans'));
    await tester.pumpAndSettle();
    expect(titlesInOrder(tester, all), all);
    await tester.tap(find.text('Lifetime'));
    await tester.pumpAndSettle();
    expect(find.textContaining('one-time payment'), findsOneWidget);
    // The sheet has its own selection.
    expect(premium.selectedId.value, 'yearly_pro');

    // The X is in the top right corner of the sheet.
    final close = find.byTooltip('Close').last;
    expect(tester.getCenter(close).dx, greaterThan(300));
    expect(
      tester.getCenter(close).dy,
      lessThan(tester.getTopLeft(find.text('Yearly').last).dy),
    );
    await tester.tap(close);
    await tester.pumpAndSettle();
    expect(find.text('Lifetime'), findsNothing);
    await tester.tap(find.text('View all plans'));
    await tester.pumpAndSettle();

    // Buying closes the sheet and leaves the premium state.
    premium.isPremium.value = true;
    await tester.pumpAndSettle();
    expect(find.text('Lifetime'), findsNothing);
    expect(find.text(AppStrings.manageSubscription.tr), findsOneWidget);
  });

  testWidgets('enabled, sequence, default plan and product ID', (tester) async {
    await startApp(
      tester,
      homePrefs,
      remoteConfig: config({
        'default_selected_plan': 'monthly',
        'plans': [
          {'plan_id': 'weekly', 'plan_title': 'Weekly'},
          {'plan_id': 'yearly', 'enabled': false},
          {
            'plan_id': 'monthly',
            'product_id': 'monthly_new',
            'plan_title': 'Monthly',
          },
        ],
        'view_all': {'enabled': false},
      }),
      plans: [...fakePlans, fakePlan('monthly_new', 4.99, PeriodUnit.month)],
    );
    await openPaywall(tester);
    expect(titlesInOrder(tester, all), ['Weekly', 'Monthly']);
    expect(find.textContaining(r'$4.99'), findsWidgets);
    expect(find.textContaining(r'$2.99'), findsNothing);
    expect(Get.find<PremiumController>().selectedId.value, 'monthly_new');
    expect(find.text('View all plans'), findsNothing);
  });

  testWidgets('no price at all until Google Play gives one', (tester) async {
    await startApp(
      tester,
      homePrefs,
      remoteConfig: config(published(paywallKey)),
      plans: const [],
    );
    await openPaywall(tester);
    // The plans are there, with nothing where the price goes.
    void expectNoPrice() {
      expect(find.textContaining(RegExp(r'[${}%]')), findsNothing);
      expect(find.textContaining('/'), findsNothing);
    }

    expectNoPrice();
    expect(titlesInOrder(tester, all), ['Yearly', 'Weekly', 'Monthly']);
    // Everything else of Remote Config is there.
    for (final text in [
      'About per month',
      'SAVE',
      'Auto-renews. Cancel anytime in Google Play.',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    final premium = Get.find<PremiumController>();
    expect(premium.selectedId.value, 'yearly_pro');
    await tester.tap(find.text('Weekly'));
    await tester.pumpAndSettle();
    expect(premium.selectedId.value, 'weekly_pro');

    // The button asks Google Play again, buys nothing and keeps the choice.
    final sent = <String>[];
    LogEventManager.onEvent = (name, _) => sent.add(name);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expectNoPrice();
    // The sheet shows a price that comes while it is open.
    await tester.tap(find.text('View all plans'));
    await tester.pumpAndSettle();
    expect(find.text('Pay once, keep it forever'), findsNothing);
    await tester.tap(find.text('Lifetime'));
    await tester.pumpAndSettle();
    expect(find.text('Pay once, keep it forever'), findsOneWidget);
    expect(find.text('one-time payment. It does not renew.'), findsOneWidget);
    expectNoPrice();
    store(premium).plans = fakePlans;
    await premium.loadPlans(select: 'weekly_pro');
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(AppSheet),
        matching: find.textContaining(r'$1.49'),
      ),
      findsWidgets,
    );
    await tester.binding.handlePopRoute();
    premium.plans.clear();
    await tester.pumpAndSettle();
    expectNoPrice();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(sent, contains('paywall_continue_click'));
    expect(sent, isNot(contains('paywall_purchase_started')));
    expect(find.textContaining(r'$1.49'), findsWidgets);
    expect(premium.selectedId.value, 'weekly_pro');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(sent, contains('paywall_purchase_started'));
  });

  testWidgets('the offer comes without a price too', (tester) async {
    final closed = <String>[];
    await startApp(
      tester,
      homePrefs,
      plans: const [],
      remoteConfig: {
        ...config(published(paywallKey)),
        offerKey: jsonEncode(published(offerKey)),
        'organic_paywall_flow_v1_0_1': '{"reopen_flow": {"enabled": false}, '
            '"inapp_flow": {"is_hard_paywall": true, '
            '"close_button_delay_seconds": 0, '
            '"open_special_offer_on_close": true}}',
      },
    );
    LogEventManager.onEvent = (name, _) => closed.add(name);
    await openPaywall(tester);
    // Nobody gets stuck on a hard paywall that sells nothing.
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    final offer = find.byType(PremiumOfferDialog);
    expect(offer, findsOneWidget);
    Finder inOffer(Pattern text) =>
        find.descendant(of: offer, matching: find.textContaining(text));
    for (final text in ['OFF', 'About per month', 'Auto-renews. Cancel']) {
      expect(inOffer(text), findsWidgets, reason: text);
    }
    expect(inOffer('Claim Discount Now'), findsOneWidget);
    expect(inOffer(RegExp(r'[${}%/]')), findsNothing);
    await tester.tap(inOffer('Claim Discount Now'));
    await tester.pumpAndSettle();
    expect(offer, findsOneWidget);
    expect(closed, isNot(contains('paywall_purchase_started')));

    // The price comes while it is open.
    final premium = Get.find<PremiumController>();
    store(premium).plans = fakePlans;
    await premium.loadPlans();
    await tester.pumpAndSettle();
    expect(inOffer(r'$11.99'), findsWidgets);
    // The delay of the X is for this button too.
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text('Maybe Later'));
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.home);
  });

  Future<void> openOffer(
    WidgetTester tester,
    Map<String, dynamic> offer, [
    List<PremiumPlanModel>? plans,
  ]) async {
    await startApp(
      tester,
      homePrefs,
      plans: plans,
      remoteConfig: {
        'organic_paywall_flow_v1_0_1': jsonEncode({
          'onboarding_flow': {'enabled': false},
          'reopen_flow': {'enabled': false},
          'inapp_flow': {
            'close_button_delay_seconds': 0,
            'open_special_offer_on_close': true,
          },
        }),
        offerKey: jsonEncode(offer),
      },
    );
    await openPaywall(tester);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
  }

  testWidgets('published offer shows the Google Play price', (tester) async {
    await openOffer(tester, published(offerKey));
    final dialog = find.byType(PremiumOfferDialog);
    Finder inDialog(String text) =>
        find.descendant(of: dialog, matching: find.textContaining(text));
    expect(inDialog(r'$11.99 /year'), findsOneWidget);
    // 11.99 against 19.99, the normal yearly plan.
    expect(inDialog('40%\nOFF'), findsOneWidget);
    expect(inDialog('Claim Discount Now'), findsOneWidget);
    // Every feature takes two lines.
    for (final text in [
      'No\nads',
      'No\ninterruptions',
      'Clean\nscreens',
      'Cancel\nanytime',
    ]) {
      expect(inDialog(text), findsOneWidget, reason: text);
    }
    // The plan subtitle is right above the button.
    expect(
      tester.getTopLeft(inDialog('Claim Discount Now')).dy -
          tester.getBottomLeft(inDialog('per month')).dy,
      inInclusiveRange(0, 40),
    );
    // The subtitle of the offer is in the letter, above the timer.
    expect(
      tester.getBottomLeft(inDialog('Go ad-free')).dy,
      lessThan(tester.getTopLeft(inDialog('Offer ends in')).dy),
    );
    await tester.tap(find.text('Maybe Later'));
    await tester.pumpAndSettle();
  });

  testWidgets('offer with other texts, product and a trial', (tester) async {
    await openOffer(
      tester,
      {
        'title': 'Sale',
        'features': ['Something new'],
        'close_text': 'Not today',
        'plan': {
          'plan_id': 'weekly',
          'product_id': 'weekly_pro_offer',
          'plan_title': 'Weekly',
          'trial_plan_subtitle':
              '{trial_days} days free, then {price}/{period}',
        },
      },
      [
        fakePlan('weekly_pro', 2.99, PeriodUnit.week),
        weekly({
          'trial': [phase('Free', 0, 'P3D', cycles: 1)],
        }, id: 'weekly_pro_offer'),
      ],
    );
    for (final text in [
      'Sale',
      'Something\nnew',
      'Weekly',
      r'3 days free, then $1.49/week',
      'Not today',
    ]) {
      expect(
        find.descendant(
          of: find.byType(PremiumOfferDialog),
          matching: find.text(text),
        ),
        findsOneWidget,
        reason: text,
      );
    }
    await tester.tap(find.text('Not today'));
    await tester.pumpAndSettle();
  });

  for (final (id, price) in [
    ('yearly_pro', r'$19.99 /year'),
    ('monthly_pro', r'$2.99 /month'),
    ('weekly_pro', r'$1.49 /week'),
    ('lifetime_pro', r'$39.99'),
  ]) {
    testWidgets('only the product ID of the offer changed to $id',
        (tester) async {
      final offer = published(offerKey);
      (offer['plan'] as Map)['product_id'] = id;
      await openOffer(tester, offer);
      Finder inDialog(Pattern text) => find.descendant(
            of: find.byType(PremiumOfferDialog),
            matching: find.textContaining(text),
          );
      expect(inDialog(price), findsOneWidget);
      // Nothing to compare with, so no saving; and no half sentences.
      expect(inDialog('%'), findsNothing);
      expect(inDialog('{'), findsNothing);
      if (id == 'lifetime_pro') {
        expect(inDialog('/'), findsNothing);
        expect(inDialog('per month'), findsNothing);
        expect(inDialog('Auto-renews'), findsNothing);
      }
      expect(inDialog('Claim Discount Now'), findsOneWidget);
      await tester.tap(find.text('Maybe Later'));
      await tester.pumpAndSettle();
    });
  }

  testWidgets('offer switched off in Remote Config', (tester) async {
    await openOffer(tester, {...published(offerKey), 'enabled': false});
    expect(find.byType(PremiumOfferDialog), findsNothing);
  });

  testWidgets('texts come only from Remote Config', (tester) async {
    await startApp(
      tester,
      homePrefs,
      remoteConfig: config({
        'screen_title': 'मेरा Title',
        'plans': [
          {'plan_id': 'monthly', 'plan_title': 'My month'},
        ],
      }),
    );
    await openPaywall(tester);
    expect(find.text('मेरा Title'), findsOneWidget);
    expect(find.text('My month'), findsOneWidget);
    for (final text in ['No ads', 'Restore', 'View all plans', 'Continue']) {
      expect(find.text(text), findsNothing, reason: text);
    }

    // Nothing at all: no plans, no price, and it can be closed.
    RemoteConfigService.testValues = noPaywallBeforeHome;
    await Get.find<PremiumController>().loadPlans();
    await tester.pumpAndSettle();
    expect(find.textContaining(r'$'), findsNothing);
    expect(find.text('My month'), findsNothing);
    await tester.pump(const Duration(seconds: 5));
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.home);
  });
}
