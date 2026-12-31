import 'package:blood_sugar_tracker/constant/app_strings.dart';
import 'package:blood_sugar_tracker/data/models/language_model.dart';
import 'package:blood_sugar_tracker/localization/app_translations.dart';
import 'package:blood_sugar_tracker/ui/record/notes_tag_sheet.dart';
import 'package:blood_sugar_tracker/utils/app_date.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

/// English on purpose: the name on the paywall and the Info part.
const _englishOnly = {
  AppStrings.paywallTitle,
  AppStrings.paywallTitleHighlight,
  AppStrings.infoAndKnowledge,
};

void main() {
  tearDown(Get.reset);

  final english = AppTranslations.textsOf('en');
  final placeholder = RegExp(r'\{\w+\}');
  Set<String?> placeholders(String text) =>
      placeholder.allMatches(text).map((m) => m[0]).toSet();

  for (final language in LanguageModel.supported) {
    test('${language.englishName} has every text', () {
      final texts = AppTranslations.textsOf(language.code);
      final missing =
          english.keys.toSet().difference(texts.keys.toSet());
      expect(missing.difference(_englishOnly), isEmpty);
      expect(texts.keys.toSet().difference(english.keys.toSet()), isEmpty);
      for (final MapEntry(:key, :value) in texts.entries) {
        expect(value.trim(), isNotEmpty, reason: key);
        expect(placeholders(value), placeholders(english[key]!), reason: key);
      }
    });
  }

  testWidgets('dates and badges follow the language', (tester) async {
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('hi'),
        home: const SizedBox(),
      ),
    );
    final date = DateTime(2026, 12, 9, 18, 1);
    expect(AppDate.dateTime(date), '9 दिस॰, 18:01');
    expect(noteTagLabel('Morning'), 'सुबह');
    expect(noteTagLabel('After coffee'), 'After coffee');
    Get.locale = const Locale('ar');
    expect(AppDate.full.format(date), contains('2026'));
    Get.locale = const Locale('en');
    expect(AppDate.dateTime(date), 'Dec 9, 18:01');
  });
}
