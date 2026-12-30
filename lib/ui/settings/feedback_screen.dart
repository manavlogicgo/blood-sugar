import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_strings.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../utils/app_toast.dart';
import '../../utils/common_appbar.dart';
import '../../utils/common_button.dart';
import '../../utils/common_textfield.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen>
    with ScreenAnalyticsMixin<FeedbackScreen> {
  final _textController = TextEditingController();

  @override
  String get analyticsScreenName => AnalyticsScreen.feedback;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.appBackground,
      appBar: CommonAppBar(
        title: AppStrings.feedback.tr,
        onBack: () {
          logBackClick();
          Get.back();
        },
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            CommonTextField(
              controller: _textController,
              hintText: AppStrings.feedbackHint.tr,
              maxLines: 6,
            ),
            const SizedBox(height: 20),
            CommonButton(
              text: AppStrings.feedbackSubmit.tr,
              backgroundColor: AppColors.accentMint,
              onTap: () {
                LogEventManager.logSettingsFeedbackSubmit();
                AppToast.show(AppStrings.feedbackThanks.tr);
                Get.back();
              },
            ),
          ],
        ),
      ),
    );
  }
}
