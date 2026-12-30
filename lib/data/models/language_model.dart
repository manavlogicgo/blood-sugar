class LanguageModel {
  final String code;
  final String name;
  final String flag;

  const LanguageModel({
    required this.code,
    required this.name,
    required this.flag,
  });

  static const List<LanguageModel> supported = [
    LanguageModel(code: 'en', name: 'English', flag: '🇺🇸'),
    LanguageModel(code: 'pt', name: 'Português', flag: '🇵🇹'),
    LanguageModel(code: 'fr', name: 'Français', flag: '🇫🇷'),
    LanguageModel(code: 'es', name: 'Español', flag: '🇪🇸'),
    LanguageModel(code: 'de', name: 'Deutsch', flag: '🇩🇪'),
    LanguageModel(code: 'ja', name: '日本語', flag: '🇯🇵'),
    LanguageModel(code: 'ko', name: '한국어', flag: '🇰🇷'),
    LanguageModel(code: 'ru', name: 'Русский', flag: '🇷🇺'),
    LanguageModel(code: 'tr', name: 'Türkçe', flag: '🇹🇷'),
    LanguageModel(code: 'pl', name: 'Polski', flag: '🇵🇱'),
    LanguageModel(code: 'it', name: 'Italiano', flag: '🇮🇹'),
    LanguageModel(code: 'ar', name: 'العربية', flag: '🇸🇦'),
    LanguageModel(code: 'zh', name: '简体中文', flag: '🇨🇳'),
    LanguageModel(code: 'hi', name: 'हिन्दी', flag: '🇮🇳'),
  ];
}
