import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import 'languages/arabic.dart';
import 'languages/chinese.dart';
import 'languages/english.dart';
import 'languages/french.dart';
import 'languages/german.dart';
import 'languages/hindi.dart';
import 'languages/italian.dart';
import 'languages/japanese.dart';
import 'languages/korean.dart';
import 'languages/polish.dart';
import 'languages/portuguese.dart';
import 'languages/russian.dart';
import 'languages/spanish.dart';
import 'languages/turkish.dart';

class AppTranslations extends Translations {
  @override
  Map<String, Map<String, String>> get keys => _keys;

  static const _languages = <String, Map<String, String>>{
    'en': en,
    'es': es,
    'pt': pt,
    'fr': fr,
    'de': de,
    'it': it,
    'pl': pl,
    'hi': hi,
    'ru': ru,
    'tr': tr,
    'ja': ja,
    'ko': ko,
    'ar': ar,
    'zh': zh,
  };

  /// A text without a translation is shown in English.
  static final Map<String, Map<String, String>> _keys = {
    for (final MapEntry(key: code, value: texts) in _languages.entries)
      code: _withGetxPlaceholders({...en, ...texts}),
  };

  static Iterable<Locale> get locales => _languages.keys.map(Locale.new);

  /// The texts written for [code], without the English ones.
  @visibleForTesting
  static Map<String, String> textsOf(String code) => _languages[code]!;

  /// The English text of [key], whatever language the app is in.
  static String englishOf(String key) => en[key] ?? key;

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
