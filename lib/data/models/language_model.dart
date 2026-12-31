class LanguageModel {
  final String code;
  final String name;
  final String englishName;
  final String flag;

  const LanguageModel({
    required this.code,
    required this.name,
    required this.englishName,
    required this.flag,
  });

  /// Languages of [codes] (`en, hi, fr`) in that order. Unknown and repeated
  /// codes are skipped; without any known code it is [supported].
  static List<LanguageModel> ordered(String codes) {
    final byCode = {for (final language in supported) language.code: language};
    final found = {
      for (final code in codes.split(',')) ?byCode[code.trim().toLowerCase()],
    }.toList();
    return found.isEmpty ? supported : found;
  }

  /// All languages of the app, in the order used when Remote Config has none.
  static const List<LanguageModel> supported = [
    LanguageModel(code: 'en', name: 'English', englishName: 'English', flag: '🇺🇸'),
    LanguageModel(code: 'pt', name: 'Português', englishName: 'Portuguese', flag: '🇵🇹'),
    LanguageModel(code: 'fr', name: 'Français', englishName: 'French', flag: '🇫🇷'),
    LanguageModel(code: 'es', name: 'Español', englishName: 'Spanish', flag: '🇪🇸'),
    LanguageModel(code: 'de', name: 'Deutsch', englishName: 'German', flag: '🇩🇪'),
    LanguageModel(code: 'ja', name: '日本語', englishName: 'Japanese', flag: '🇯🇵'),
    LanguageModel(code: 'ko', name: '한국어', englishName: 'Korean', flag: '🇰🇷'),
    LanguageModel(code: 'ru', name: 'Русский', englishName: 'Russian', flag: '🇷🇺'),
    LanguageModel(code: 'tr', name: 'Türkçe', englishName: 'Turkish', flag: '🇹🇷'),
    LanguageModel(code: 'pl', name: 'Polski', englishName: 'Polish', flag: '🇵🇱'),
    LanguageModel(code: 'it', name: 'Italiano', englishName: 'Italian', flag: '🇮🇹'),
    LanguageModel(code: 'ar', name: 'العربية', englishName: 'Arabic', flag: '🇸🇦'),
    LanguageModel(code: 'zh', name: '简体中文', englishName: 'Chinese', flag: '🇨🇳'),
    LanguageModel(code: 'hi', name: 'हिन्दी', englishName: 'Hindi', flag: '🇮🇳'),
  ];
}
