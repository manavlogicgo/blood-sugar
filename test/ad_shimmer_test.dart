import 'package:blood_sugar_tracker/services/ad_service/ad_format.dart';
import 'package:blood_sugar_tracker/services/ad_service/ad_shimmer.dart';
import 'package:blood_sugar_tracker/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => AppColors.isDark = false);

  Future<void> show(WidgetTester tester, Widget shimmer) => tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Align(alignment: Alignment.topCenter, child: shimmer),
        ),
      );

  // An overflow would fail the test by itself.
  testWidgets('every native size fits its ad, on narrow and wide screens',
      (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    for (final width in [280.0, 360.0, 800.0]) {
      tester.view.physicalSize = Size(width, 700);
      for (final variant in NativeAdVariant.values) {
        AppColors.isDark = !AppColors.isDark;
        await show(tester, NativeAdShimmer(variant: variant));
        expect(
          tester.getSize(find.byType(NativeAdShimmer)),
          Size(width, variant.height),
        );
      }
      for (final height in [50.0, 60.0, 100.0, 250.0]) {
        await show(tester, BannerAdShimmer(height: height));
        expect(tester.getSize(find.byType(BannerAdShimmer)).height, height);
      }
      await show(tester, const FullNativeAdShimmer());
      expect(
        tester.getSize(find.byType(FullNativeAdShimmer)),
        Size(width, 700),
      );
    }
  });
}
