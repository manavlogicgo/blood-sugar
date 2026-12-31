import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_strings.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../services/log_event_manager.dart';
import '../../services/shortcut_service.dart';
import '../../utils/common_button.dart';
import 'uninstall_widgets.dart';

/// Says thanks, then opens the system page with the Uninstall button. A user
/// who comes back from there without uninstalling lands on home.
class UninstallThankYouScreen extends StatefulWidget {
  const UninstallThankYouScreen({super.key});

  @override
  State<UninstallThankYouScreen> createState() =>
      _UninstallThankYouScreenState();
}

class _UninstallThankYouScreenState extends State<UninstallThankYouScreen>
    with ScreenAnalyticsMixin<UninstallThankYouScreen> {
  Timer? _timer;
  bool _openedAppInfo = false;
  late final AppLifecycleListener _lifecycle;

  @override
  String get analyticsScreenName => AnalyticsScreen.uninstallThankYou;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _onResume);
    _timer = Timer(const Duration(seconds: 2), _openAppInfo);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _openAppInfo() async {
    LogEventManager.logEvent('uninstall_app_info_open');
    _openedAppInfo = true;
    // Stays on this screen when the page cannot be opened.
    if (!await ShortcutService.openAppInfo()) _openedAppInfo = false;
  }

  void _onResume() {
    if (_openedAppInfo && mounted) goHome();
  }

  @override
  Widget build(BuildContext context) {
    return UninstallScaffold(
      adLabel: ADLabelKey.uninstallThankYouNative,
      backToHome: true,
      onBackClick: logBackClick,
      footer: CommonButton(
        text: AppStrings.backToHome.tr,
        onTap: () {
          LogEventManager.logClick(analyticsScreenName, 'back_to_home');
          goHome();
        },
      ),
      children: [
        const SizedBox(height: 40),
        UninstallHeader(
          icon: Icons.favorite_rounded,
          title: AppStrings.uninstallThanksTitle.tr,
          message: AppStrings.uninstallThanksDesc.tr,
        ),
      ],
    );
  }
}
