import 'package:flutter/material.dart';

class ArticleSection {
  final String heading;
  final String body;
  const ArticleSection({required this.heading, required this.body});
}

class BloodSugarArticleModel {
  final String id;
  final String title;
  final Color cardColor;
  final bool darkTitleText;
  final IconData icon;
  final String intro;
  final List<ArticleSection> sections;

  const BloodSugarArticleModel({
    required this.id,
    required this.title,
    required this.cardColor,
    this.darkTitleText = false,
    required this.icon,
    required this.intro,
    required this.sections,
  });
}
