import 'dart:convert';
import 'dart:io';

import 'package:blood_sugar_tracker/constant/app_strings.dart';
import 'package:blood_sugar_tracker/controllers/home/home_controller.dart';
import 'package:blood_sugar_tracker/data/models/blood_sugar_article_model.dart';
import 'package:blood_sugar_tracker/localization/app_translations.dart';
import 'package:blood_sugar_tracker/routes/app_routes.dart';
import 'package:blood_sugar_tracker/services/log_event_manager.dart';
import 'package:blood_sugar_tracker/services/remote_config_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'app_harness.dart';
import 'published_config.dart';

final languages = AppTranslations.locales.map((l) => l.languageCode).toList();

/// All article keys as published.
Map<String, String> publishedArticles() => {
      for (final code in languages)
        'articles_$code': jsonEncode(published('articles_$code')),
    };

Map<String, dynamic> article(String id, String title) => {
      'id': id,
      'title': title,
      'intro': 'Intro',
      'sections': [
        {'heading': 'Heading', 'body': 'Body'},
      ],
    };

String library(List<Map<String, dynamic>> articles) =>
    jsonEncode({'articles': articles});

void main() {
  tearDown(resetApp);

  Future<void> openInfo(WidgetTester tester) async {
    Get.find<HomeController>().changeTab(1);
    await tester.pumpAndSettle();
  }

  test('the published articles are complete in every language', () {
    RemoteConfigService.testValues = publishedArticles();
    final numbers = RegExp(r'\d+(\.\d+)?|mg/dL|mmol/L|HbA1c|%');
    List<String?> found(BloodSugarArticleModel one) => [
          for (final text in [
            one.title,
            one.intro,
            for (final section in one.sections) ...[
              section.heading,
              section.body,
            ],
          ])
            (numbers.allMatches(text).map((m) => m[0]!).toList()..sort())
                .join(' '),
        ];

    final english = RemoteConfigService.articlesIn('en');
    expect(english.articles, hasLength(14));
    for (final code in languages) {
      final own = RemoteConfigService.articlesIn(code);
      expect(own.badge, isNotNull, reason: code);
      expect(own.note, isNotNull, reason: code);
      expect(own.sourcesLabel, isNotNull, reason: code);
      if (code != 'en') expect(own.note, isNot(english.note), reason: code);
      expect(own.articles, hasLength(english.articles.length), reason: code);
      for (final (index, one) in own.articles.indexed) {
        final original = english.articles[index];
        final reason = '$code ${one.id}';
        expect(one.id, original.id, reason: reason);
        expect(one.sources, isNotEmpty, reason: reason);
        // The same targets and doses everywhere. These languages count the
        // "830 million" of the intro in other steps.
        final skip = one.id == 'learn_diabetes' &&
            const {'ja', 'ko', 'zh', 'hi'}.contains(code);
        List<String?> compared(BloodSugarArticleModel article) =>
            [...found(article)]..removeRange(1, skip ? 2 : 1);
        expect(compared(one), compared(original), reason: reason);
        if (code == 'en') continue;
        expect(one.title, isNot(original.title), reason: reason);
        expect(one.intro, isNot(original.intro), reason: reason);
        expect(one.englishTitle, original.title, reason: reason);
      }
      // The template is built from the files that are easy to edit.
      final file = File('remote_config/articles/$code.json');
      expect(
        jsonDecode(file.readAsStringSync()),
        published('articles_$code'),
        reason: code,
      );
    }
  });

  test('Arabic keeps a number and its unit together', () {
    RemoteConfigService.testValues = publishedArticles();
    final low = RemoteConfigService.articlesIn('ar')
        .articles
        .firstWhere((one) => one.id == 'low_blood_sugar');
    expect(low.intro, contains('\u206670 mg/dL\u2069'));
    expect(low.intro, contains('\u20663.9 mmol/L\u2069'));
    final english = RemoteConfigService.articlesIn('en').articles;
    expect(english.first.intro, isNot(contains('\u2066')));
  });

  test('English decides the order and fills what a language does not have', () {
    RemoteConfigService.testValues = {
      'articles_en': library([
        {...article('new', 'New'), 'color': '#FFB84D', 'icon': 'walk'},
        article('old', 'Old'),
        {...article('off', 'Off'), 'enabled': false},
      ]),
      'articles_hi': library([
        article('old', 'Purana'),
        article('off', 'Band'),
        {'id': 'new', 'title': 'Adhura'},
      ]),
      'articles_fr': 'broken',
    };
    List<String> titles(String code) => [
          for (final one in RemoteConfigService.articlesIn(code).articles)
            one.title,
        ];
    expect(titles('hi'), ['New', 'Purana']);
    expect(titles('fr'), ['New', 'Old']);
    final first = RemoteConfigService.articlesIn('hi').articles.first;
    expect(first.icon, Icons.directions_walk_rounded);
    expect(first.darkTitleText, isTrue);

    RemoteConfigService.testValues = {
      'articles_hi': library([article('old', 'Purana')]),
    };
    expect(titles('hi'), ['Purana']);
    expect(titles('en'), isEmpty);
  });

  for (final code in languages) {
    testWidgets('every article opens and fits in $code', (tester) async {
      await startApp(
        tester,
        {...homePrefs, 'selected_language_code': code},
        remoteConfig: {...noPaywallBeforeHome, ...publishedArticles()},
      );
      expect(Get.locale?.languageCode, code);
      final events = <Map<String, dynamic>?>[];
      LogEventManager.onEvent = (name, params) {
        if (name == 'article_open_click') events.add(params);
      };
      await openInfo(tester);
      final all = RemoteConfigService.articlesIn(code);
      for (final one in all.articles) {
        final card = find.text(one.title);
        await tester.scrollUntilVisible(
          card,
          200,
          scrollable: find
              .ancestor(
                of: find.byType(InkWell),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
        await tester.tap(card);
        await tester.tap(card, warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(Get.currentRoute, AppRoutes.articleDetail);
        expect(find.text(one.sections.last.body), findsOneWidget);
        expect(find.text(all.note!), findsOneWidget);
        expect(find.textContaining(one.sources.first), findsOneWidget);
        Get.back();
        await tester.pumpAndSettle();
      }
      expect(
        [for (final event in events) event?['title']],
        [
          for (final one in RemoteConfigService.articlesIn('en').articles)
            one.title,
        ],
      );
    });
  }

  testWidgets('without articles it offers to try again', (tester) async {
    await startApp(tester, homePrefs);
    await openInfo(tester);
    expect(find.text(AppStrings.articlesUnavailable.tr), findsOneWidget);
    RemoteConfigService.testFetch = () async =>
        RemoteConfigService.testValues = {
          'articles_en': library([article('one', 'It is here')]),
        };
    await tester.tap(find.text(AppStrings.retry.tr));
    await tester.pumpAndSettle();
    expect(find.text('It is here'), findsOneWidget);
    expect(find.text(AppStrings.articlesUnavailable.tr), findsNothing);
  });
}
