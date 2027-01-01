import 'package:blood_sugar_tracker/controllers/home/home_controller.dart';
import 'package:blood_sugar_tracker/controllers/info/info_controller.dart';
import 'package:blood_sugar_tracker/controllers/tracker/tracker_controller.dart';
import 'package:blood_sugar_tracker/data/models/blood_sugar_record_model.dart';
import 'package:blood_sugar_tracker/routes/app_routes.dart';
import 'package:blood_sugar_tracker/services/ad_service/ad_label_key.dart';
import 'package:blood_sugar_tracker/utils/common_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ads_test.dart' show FakeAdsSdk, adsConfig;
import 'app_harness.dart';
import 'articles_test.dart' show publishedArticles;

/// Only [label] has an ad, so that there is one to measure.
Map<String, String> only(String label, {String type = 'native_medium'}) => {
  ...adsConfig({
    label: {'adsType': type, 'ad_unit_id': 'a', 'auto_refresh': false},
  }),
  ...publishedArticles(),
};

void main() {
  tearDown(resetApp);

  Future<FakeAdsSdk> start(
    WidgetTester tester,
    String label, {
    Map<String, Object> prefs = homePrefs,
    bool hasAd = true,
  }) async {
    final sdk = FakeAdsSdk(tester);
    if (!hasAd) sdk.unitsWithoutAd.add('a');
    await startApp(
      tester,
      {...prefs, 'app_open_count': 5},
      remoteConfig: only(label),
    );
    await sdk.pump();
    return sdk;
  }

  Future<void> open(
    WidgetTester tester,
    FakeAdsSdk sdk,
    String route, [
    Object? arguments,
  ]) async {
    Get.toNamed(route, arguments: arguments);
    await tester.pumpAndSettle();
    await sdk.pump();
  }

  void addRecords() => Get.find<TrackerController>().records.assignAll([
    for (var i = 0; i < 12; i++)
      BloodSugarRecordModel(
        id: '$i',
        valueMgDl: 100,
        condition: SugarCondition.fasting,
        dateTime: DateTime.now().subtract(Duration(days: i)),
      ),
  ]);

  /// Left, right and bottom to the edges of the screen; top to [above].
  void expectAtEdge(WidgetTester tester, Finder? above) {
    final ad = tester.getRect(find.byType(AdWidget));
    final screen = tester.getRect(find.byType(Navigator).first);
    expect(ad.left - screen.left, 8, reason: 'left');
    expect(screen.right - ad.right, 8, reason: 'right');
    expect(screen.bottom - ad.bottom, 8, reason: 'bottom');
    if (above != null) {
      expect(ad.top - tester.getRect(above).bottom, 8, reason: 'top');
    }
  }

  final button = find.byType(CommonButton).last;

  testWidgets('first language', (tester) async {
    await start(tester, ADLabelKey.languageScreen, prefs: const {});
    expect(Get.currentRoute, AppRoutes.language);
    expectAtEdge(tester, button);
  });

  testWidgets('onboarding', (tester) async {
    await start(
      tester,
      ADLabelKey.onboarding1,
      prefs: const {'is_language_done': true},
    );
    expect(Get.currentRoute, AppRoutes.onboarding);
    expectAtEdge(tester, button);
  });

  for (final (route, label, hasButton) in [
    (AppRoutes.selectUnit, ADLabelKey.unitScreen, true),
    (AppRoutes.language, ADLabelKey.settingLanguage, true),
    (AppRoutes.addEditRecord, ADLabelKey.recordBottomAd, true),
    (AppRoutes.history, ADLabelKey.historyBottomAd, false),
    (AppRoutes.articleDetail, ADLabelKey.articleDetailBottomAd, false),
    (AppRoutes.uninstallRetention, ADLabelKey.uninstallRetentionNative, false),
    (AppRoutes.uninstallReason, ADLabelKey.uninstallReasonNative, false),
    (AppRoutes.uninstallThankYou, ADLabelKey.uninstallThankYouNative, false),
  ]) {
    testWidgets(route, (tester) async {
      final sdk = await start(tester, label);
      addRecords();
      await open(
        tester,
        sdk,
        route,
        route == AppRoutes.articleDetail
            ? Get.put(InfoController()).library.articles.first
            : route == AppRoutes.language
            ? {'isFirstTime': false}
            : null,
      );
      expectAtEdge(tester, hasButton ? button : null);
    });
  }

  testWidgets('exit sheet', (tester) async {
    final sdk = await start(tester, ADLabelKey.exitSheetAd);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await sdk.pump();
    expectAtEdge(tester, button);
  });

  /// What is next to the ad in its list, without its side space.
  (double, double) gapsOf(WidgetTester tester, Finder cards) {
    final ad = tester.getRect(find.byType(AdWidget));
    final rects = [
      for (final e in cards.evaluate())
        tester.getRect(find.byElementPredicate((x) => x == e)),
    ];
    final above = rects.where((r) => r.bottom <= ad.top).map((r) => r.bottom);
    final below = rects.where((r) => r.top >= ad.bottom).map((r) => r.top);
    return (
      ad.top - above.reduce((a, b) => a > b ? a : b),
      below.reduce((a, b) => a < b ? a : b) - ad.bottom,
    );
  }

  void expectBetween(WidgetTester tester, Finder cards) {
    final ad = tester.getRect(find.byType(AdWidget));
    expect((ad.left, 375 - ad.right), (10, 10));
    final (top, bottom) = gapsOf(tester, cards);
    expect((top, bottom), (10, 10));
  }

  final cards = find.byWidgetPredicate(
    (w) => w is Container && w.decoration != null,
  );

  testWidgets('target range', (tester) async {
    final sdk = await start(tester, ADLabelKey.targetRangeBottomAd);
    await open(tester, sdk, AppRoutes.editTargetRange);
    expectBetween(tester, cards);
  });

  testWidgets('tracker, info and settings', (tester) async {
    final sdk = await start(tester, ADLabelKey.trackerMiddleAd);
    addRecords();
    await tester.pumpAndSettle();
    await sdk.pump();
    final ad = tester.getRect(find.byType(AdWidget));
    expect((ad.left, 375 - ad.right), (10, 10));
    expect(
      tester.getRect(find.text('Records')).top - ad.bottom,
      closeTo(10, 8),
    );
  });

  for (final (tab, label, next) in [
    (1, ADLabelKey.infoMiddleAd, find.byType(InkWell)),
    (2, ADLabelKey.settingsMiddleAd, null),
  ]) {
    testWidgets('tab $tab', (tester) async {
      final sdk = await start(tester, label);
      Get.find<HomeController>().changeTab(tab);
      await tester.pumpAndSettle();
      await sdk.pump();
      if (next != null) return expectBetween(tester, next);
      final ad = tester.getRect(find.byType(AdWidget));
      expect((ad.left, 375 - ad.right), (10, 10));
      expect(tester.getRect(find.text('More')).top - ad.bottom, 10);
    });
  }

  testWidgets('without an ad the button keeps its space', (tester) async {
    final sdk = await start(tester, ADLabelKey.unitScreen, hasAd: false);
    await open(tester, sdk, AppRoutes.selectUnit);
    expect(find.byType(AdWidget), findsNothing);
    expect(812 - tester.getRect(button).bottom, 36);
  });
}
