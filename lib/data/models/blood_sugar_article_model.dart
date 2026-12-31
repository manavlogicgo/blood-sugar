import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import 'remote_json.dart';

class ArticleSection {
  const ArticleSection({required this.heading, required this.body});

  final String heading;
  final String body;
}

class BloodSugarArticleModel {
  const BloodSugarArticleModel({
    required this.id,
    required this.title,
    required this.englishTitle,
    required this.cardColor,
    required this.icon,
    required this.intro,
    required this.sections,
    required this.sources,
  });

  final String id;
  final String title;

  /// For events, so that one article has one name in every language.
  final String englishTitle;
  final Color cardColor;
  final IconData icon;
  final String intro;
  final List<ArticleSection> sections;

  /// Where the facts come from, such as "World Health Organization".
  final List<String> sources;

  /// Light cards need dark text.
  bool get darkTitleText => cardColor.computeLuminance() > 0.45;
}

/// Remote Config `articles_<language>`: the articles of Info & Knowledge.
/// The app has none of its own.
///
/// `articles_en` decides which articles there are, in what order, and their
/// icon, color and sources. The other languages only have the texts; an article
/// that is missing there is shown in English.
class ArticlesConfig {
  ArticlesConfig.fromJson(this._json);

  final Map<String, dynamic> _json;

  /// Articles by their id, in the order of the JSON.
  late final Map<String, Map<String, dynamic>> _byId = {
    if (_json['articles'] case final List<dynamic> list)
      for (final item in list)
        if (item is Map<String, dynamic>)
          ?item.textOrNull('id'): item,
  };
}

/// What Info & Knowledge shows in one language.
class ArticleLibrary {
  ArticleLibrary(this._own, this._english);

  final ArticlesConfig _own;
  final ArticlesConfig _english;

  String? _text(String key) =>
      _own._json.textOrNull(key) ?? _english._json.textOrNull(key);

  /// Small label above the title, such as "HEALTH GUIDE".
  String? get badge => _text('badge_text');

  /// That this is no medical advice.
  String? get note => _text('note_text');

  /// In front of the names of the sources.
  String? get sourcesLabel => _text('sources_text');

  late final List<BloodSugarArticleModel> articles = [
    for (final id in {..._english._byId.keys, ..._own._byId.keys})
      ?_article(id),
  ];

  BloodSugarArticleModel? _article(String id) {
    final english = _english._byId[id] ?? const <String, dynamic>{};
    final own = _own._byId[id] ?? const <String, dynamic>{};
    if (!english.flag('enabled', true) || !own.flag('enabled', true)) {
      return null;
    }
    // Never half in one language and half in another.
    final texts = _isComplete(own) ? own : english;
    if (!_isComplete(texts)) return null;
    final title = texts.textOrNull('title')!;
    return BloodSugarArticleModel(
      id: id,
      title: _readable(title),
      englishTitle: english.textOrNull('title') ?? title,
      cardColor:
          _color(english.textOrNull('color') ?? own.textOrNull('color')),
      icon: _icons[english.textOrNull('icon') ?? own.textOrNull('icon')] ??
          Icons.menu_book_rounded,
      intro: _readable(texts.textOrNull('intro') ?? ''),
      sections: _sections(texts),
      sources: english.texts('sources', own.texts('sources')),
    );
  }

  static final _arabic = RegExp('[\u0600-\u06FF]');
  static final _amount = RegExp(
    r'(?<![A-Za-z\d.-])\d+(\.\d+)?(-\d+)?( ?(mg/dL|mmol/L|ml|%))?',
  );

  /// Arabic runs from right to left and would move the unit away from its
  /// number: "70 mg/dL" is kept together with invisible marks.
  static String _readable(String text) => !_arabic.hasMatch(text)
      ? text
      : text.replaceAllMapped(
          _amount,
          (match) => '\u2066${match[0]}\u2069',
        );

  static bool _isComplete(Map<String, dynamic> json) =>
      json.textOrNull('title') != null && _sections(json).isNotEmpty;

  static List<ArticleSection> _sections(Map<String, dynamic> json) => [
        if (json['sections'] case final List<dynamic> list)
          for (final item in list)
            if (item is Map<String, dynamic>)
              if (item.textOrNull('body') case final body?)
                ArticleSection(
                  heading: _readable(item.textOrNull('heading') ?? ''),
                  body: _readable(body),
                ),
      ];

  /// `#0663EC`; the blue of the app when it is missing or wrong.
  static Color _color(String? hex) {
    final digits = hex?.replaceFirst('#', '') ?? '';
    final value = digits.length == 6 ? int.tryParse(digits, radix: 16) : null;
    return value == null ? AppColors.articleBrand : Color(0xFF000000 | value);
  }

  /// The names `icon` can have; a book for any other.
  static const _icons = {
    'drop': Icons.bloodtype_rounded,
    'medical': Icons.medical_services_rounded,
    'warning': Icons.warning_amber_rounded,
    'list': Icons.assignment_rounded,
    'down': Icons.trending_down_rounded,
    'up': Icons.trending_up_rounded,
    'home': Icons.home_repair_service_rounded,
    'food': Icons.restaurant_rounded,
    'bread': Icons.bakery_dining_rounded,
    'shield': Icons.health_and_safety_rounded,
    'sick': Icons.sick_rounded,
    'heart': Icons.monitor_heart_rounded,
    'check': Icons.fact_check_rounded,
    'pill': Icons.medication_rounded,
    'walk': Icons.directions_walk_rounded,
    'sleep': Icons.bedtime_rounded,
    'stress': Icons.self_improvement_rounded,
    'water': Icons.water_drop_rounded,
    'test': Icons.science_rounded,
    'eye': Icons.visibility_rounded,
    'family': Icons.family_restroom_rounded,
    'book': Icons.menu_book_rounded,
  };
}
