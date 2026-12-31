import 'dart:convert';
import 'dart:io';

import 'package:blood_sugar_tracker/controllers/language/language_controller.dart';
import 'package:blood_sugar_tracker/data/models/language_model.dart';
import 'package:blood_sugar_tracker/routes/app_routes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'app_harness.dart';

List<String> _codes(List<LanguageModel> languages) =>
    [for (final language in languages) language.code];

void main() {
  tearDown(resetApp);

  test('Remote Config decides the order; bad codes are skipped', () {
    expect(
      _codes(LanguageModel.ordered('hi, EN ,xx,, hi,fr')),
      ['hi', 'en', 'fr'],
    );
    expect(LanguageModel.ordered(''), LanguageModel.supported);
    expect(LanguageModel.ordered('xx, yy'), LanguageModel.supported);
  });

  test('every country in the Firebase template has all app languages', () {
    final template = jsonDecode(
      File('remote_config/remote_config_template.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final list = template['parameters']['list_language'];
    final countries = list['conditionalValues'] as Map<String, dynamic>;
    final all = _codes(LanguageModel.supported);

    // The default is the order the app had before.
    expect(list['defaultValue']['value'], all.join(', '));
    for (final MapEntry(key: name, :value) in countries.entries) {
      final codes = (value['value'] as String).split(', ');
      expect(codes, unorderedEquals(all), reason: name);
      expect(codes.first, 'en', reason: name);
    }

    final conditions = template['conditions'] as List;
    expect([for (final c in conditions) c['name']], countries.keys);
    // A country in two conditions would silently use only the first one.
    final used = [
      for (final c in conditions)
        ...RegExp("'([A-Z]{2})'")
            .allMatches(c['expression'] as String)
            .map((m) => m[1]),
    ];
    expect(used.toSet(), hasLength(used.length));
  });

  testWidgets('first launch shows the languages in that order',
      (tester) async {
    await startApp(
      tester,
      {},
      remoteConfig: {...noPaywallBeforeHome, 'list_language': 'en, hi, pt'},
    );
    expect(Get.currentRoute, AppRoutes.language);
    final english = tester.getTopLeft(find.text('English').first);
    final hindi = tester.getTopLeft(find.text('हिन्दी'));
    final portuguese = tester.getTopLeft(find.text('Português'));
    expect(english.dx, lessThan(hindi.dx));
    expect(hindi.dy, lessThan(portuguese.dy));
    expect(find.text('Français'), findsNothing);

    await tester.tap(find.text('हिन्दी'));
    await tester.pump();
    expect(Get.find<LanguageController>().selectedCode.value, 'hi');
  });
}
