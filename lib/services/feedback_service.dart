import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../constant/app_constant.dart';
import '../constant/app_strings.dart';
import '../data/models/uninstall_reason.dart';
import '../localization/app_translations.dart';
import 'firebase_service.dart';
import 'marketing/attribution_service.dart';

enum FeedbackTopic {
  suggestion('suggestion', AppStrings.topicSuggestion),
  problem('problem', AppStrings.topicProblem),
  ads('ads', AppStrings.topicAds),
  premium('premium', AppStrings.topicPremium),
  other('other', AppStrings.topicOther);

  const FeedbackTopic(this.id, this.textKey);

  final String id;
  final String textKey;
}

/// Saves uninstall reasons and feedback in Firestore. The app can only add
/// documents, never read them (see firestore.rules).
///
/// Every text chosen from a list is saved in English, whatever language the
/// app is in. What the user types stays as typed. No blood sugar data and
/// nothing that identifies the user is added.
class FeedbackService {
  FeedbackService._();

  static const uninstallCollection = 'uninstall_reasons';
  static const feedbackCollection = 'user_feedback';

  /// Replaces Firestore in tests.
  @visibleForTesting
  static Future<void> Function(String collection, Map<String, Object> data)?
      testSaver;

  static Future<bool> saveUninstallReason(
    UninstallReason reason, {
    String note = '',
  }) =>
      _save(uninstallCollection, {
        'reason': AppTranslations.englishOf(reason.textKey),
        'reason_id': reason.id,
        if (note.isNotEmpty) 'note': note,
      });

  /// [stars] when the user came from the rate us sheet.
  static Future<bool> saveFeedback(
    FeedbackTopic topic, {
    required String message,
    int? stars,
  }) =>
      _save(feedbackCollection, {
        'topic': AppTranslations.englishOf(topic.textKey),
        'topic_id': topic.id,
        'message': message,
        'stars': ?stars,
      });

  /// False when it was refused. Without internet Firestore keeps the document
  /// and sends it later, so that counts as saved.
  static Future<bool> _save(String collection, Map<String, Object> data) async {
    final document = {
      ...data,
      'app_language': AppTranslations.codeOf(Get.locale),
      'app_version': appVersion,
      'platform': defaultTargetPlatform.name,
      'install_source': AttributionService.source.name,
    };
    try {
      final test = testSaver;
      if (test != null) {
        await test(collection, document);
        return true;
      }
      if (!FirebaseService.isReady) return false;
      await FirebaseFirestore.instance.collection(collection).add({
        ...document,
        'created_at': FieldValue.serverTimestamp(),
      }).timeout(const Duration(seconds: 5));
      return true;
    } on TimeoutException {
      return true;
    } catch (e) {
      debugPrint('[Feedback] not saved: $e');
      return false;
    }
  }
}
