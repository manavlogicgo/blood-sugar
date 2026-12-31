import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_strings.dart';
import '../../constant/font_sizes.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/app_update_service.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';

/// Offers a soft update on the first tab as soon as nothing else is in the
/// way. Takes no space until the update is downloaded and needs a restart.
class SoftUpdateBar extends StatefulWidget {
  const SoftUpdateBar({super.key, required this.isFirstTab});

  final bool isFirstTab;

  @override
  State<SoftUpdateBar> createState() => _SoftUpdateBarState();
}

class _SoftUpdateBarState extends State<SoftUpdateBar> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (AppUpdateService.shouldCheckSoft) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => _check());
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  bool get _canAsk {
    if (!mounted || !widget.isFirstTab) return false;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    return (lifecycle == null || lifecycle == AppLifecycleState.resumed) &&
        (ModalRoute.of(context)?.isCurrent ?? false) &&
        !ADService.isFullScreenAdShowing;
  }

  void _check() {
    if (_canAsk) AppUpdateService.runSoftUpdate(canAsk: () => _canAsk);
  }

  void _restart() {
    LogEventManager.logClick(AnalyticsScreen.home, 'update_restart');
    AppUpdateService.installDownloaded();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final ready = AppUpdateService.isReadyToInstall.value;
      if (!ready || !widget.isFirstTab) return const SizedBox.shrink();
      return Container(
        // Away from the banner below, so nobody taps the ad by mistake.
        margin: const EdgeInsets.fromLTRB(16, 6, 16, 14),
        padding: const EdgeInsetsDirectional.only(start: 14, end: 6),
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.dividerColor),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                AppStrings.updateReady.tr,
                style: TextStyle(
                  color: AppColors.primaryText,
                  fontSize: FontSizes.text14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            TextButton(
              onPressed: _restart,
              child: Text(
                AppStrings.restart.tr,
                style: TextStyle(
                  color: AppColors.accent,
                  fontSize: FontSizes.text14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}
