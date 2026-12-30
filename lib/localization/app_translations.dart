import 'dart:ui';
import 'package:get/get.dart';

import 'languages/english.dart' as english;
import 'languages/other_languages.dart';

class AppTranslations extends Translations {
  @override
  Map<String, Map<String, String>> get keys => _keys;

  static final Map<String, Map<String, String>> _keys = {
    'en': _withGetxPlaceholders(english.en),
    'es': _withGetxPlaceholders({...english.en, ...esOverrides}),
    'pt': _withGetxPlaceholders({...english.en, ...ptOverrides}),
    'fr': _withGetxPlaceholders({...english.en, ...frOverrides}),
    'de': _withGetxPlaceholders({...english.en, ...deOverrides}),
    'hi': _withGetxPlaceholders({...english.en, ...hiOverrides}),
    'ru': _withGetxPlaceholders({...english.en, ...ruOverrides}),
    'tr': _withGetxPlaceholders({...english.en, ...trOverrides}),
    'ja': _withGetxPlaceholders({...english.en, ...jaOverrides}),
    'ko': _withGetxPlaceholders({...english.en, ...koOverrides}),
    'it': _withGetxPlaceholders({...english.en, ...itOverrides}),
    'pl': _withGetxPlaceholders({...english.en, ...plOverrides}),
    'ar': _withGetxPlaceholders({...english.en, ...arOverrides}),
    'zh': _withGetxPlaceholders({...english.en, ...zhOverrides}),
  };

  static Locale localeFor(String code) {
    final clean = code.trim().toLowerCase();
    return Locale(clean.isEmpty ? 'en' : clean);
  }

  static bool isSupported(String code) =>
      _keys.containsKey(code.trim().toLowerCase());

  static String codeOf(Locale? locale) => locale?.languageCode ?? 'en';

  static final RegExp _bracePlaceholder = RegExp(r'\{(\w+)\}');

  static Map<String, String> _withGetxPlaceholders(Map<String, String> map) {
    return map.map(
      (key, value) => MapEntry(
        key,
        value.replaceAllMapped(_bracePlaceholder, (m) => '@${m[1]}'),
      ),
    );
  }
}
