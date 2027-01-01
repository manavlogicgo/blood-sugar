import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_strings.dart';
import '../../constant/font_sizes.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../services/feedback_service.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../utils/app_toast.dart';
import '../../utils/common_appbar.dart';
import '../../utils/common_button.dart';
import '../../utils/common_textfield.dart';
import '../../utils/unsaved_input.dart';

/// Feedback, saved in Firestore. The rate us sheet opens it with
/// `{'stars': 1..3}`.
class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen>
    with ScreenAnalyticsMixin<FeedbackScreen>, UnsavedInput<FeedbackScreen> {
  final _textController = TextEditingController();
  final int? _stars = switch (Get.arguments) {
    {'stars': final int stars} => stars,
    _ => null,
  };
  FeedbackTopic _topic = FeedbackTopic.suggestion;
  bool _sending = false;

  @override
  String get analyticsScreenName => AnalyticsScreen.feedback;

  @override
  bool get hasUnsavedInput => _textController.text.trim().isNotEmpty;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_sending) return;
    final message = _textController.text.trim();
    if (message.isEmpty) {
      AppToast.show(AppStrings.feedbackEmpty.tr);
      return;
    }
    LogEventManager.logFeedbackSubmit(topic: _topic.id, rating: _stars);
    FocusScope.of(context).unfocus();
    setState(() => _sending = true);
    final saved = await FeedbackService.saveFeedback(
      _topic,
      message: message,
      stars: _stars,
    );
    if (!mounted) return;
    setState(() => _sending = false);
    AppToast.show(
      saved ? AppStrings.feedbackThanks.tr : AppStrings.feedbackFailed.tr,
    );
    // The text stays when it could not be sent.
    if (saved) Get.back();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.appBackground,
      appBar: CommonAppBar(
        title: AppStrings.feedback.tr,
        onBack: goBack,
        backAdKey: backAdKey,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            AppStrings.feedbackTopic.tr,
            style: TextStyle(
              color: AppColors.primaryText,
              fontSize: FontSizes.text15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final topic in FeedbackTopic.values)
                _TopicChip(
                  text: topic.textKey.tr,
                  selected: topic == _topic,
                  onTap: () {
                    LogEventManager.logClick(
                      analyticsScreenName,
                      'topic',
                      {'topic': topic.id},
                    );
                    setState(() => _topic = topic);
                  },
                ),
            ],
          ),
          const SizedBox(height: 16),
          CommonTextField(
            controller: _textController,
            hintText: AppStrings.feedbackHint.tr,
            maxLines: 6,
            maxLength: 1000,
          ),
          const SizedBox(height: 20),
          CommonButton(
            text: _sending
                ? AppStrings.pleaseWait.tr
                : AppStrings.feedbackSubmit.tr,
            enabled: !_sending,
            onTap: _submit,
          ),
        ],
      ),
    );
  }
}

class _TopicChip extends StatelessWidget {
  const _TopicChip({
    required this.text,
    required this.selected,
    required this.onTap,
  });

  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.accentFill : AppColors.cardSurface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppColors.accent : AppColors.dividerColor,
            ),
          ),
          child: Text(
            text,
            style: TextStyle(
              color: selected ? AppColors.onAccent : AppColors.primaryText,
              fontSize: FontSizes.text14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
