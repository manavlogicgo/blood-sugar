import 'dart:async';

import 'package:get/get.dart';

import '../../constant/app_strings.dart';
import '../../services/log_event_manager.dart';
import '../../services/notifications/local_notification_service.dart';
import '../../utils/app_toast.dart';
import '../../utils/records_report.dart';
import '../../utils/share_helper.dart';
import '../tracker/tracker_controller.dart';

class SettingsController extends GetxController {
  TrackerController get tracker => Get.find<TrackerController>();

  /// Free for everyone.
  Future<void> exportCsv() async {
    if (ShareHelper.isBusy) return;
    LogEventManager.logClick('settings', 'export');
    if (tracker.records.isEmpty) {
      AppToast.show(AppStrings.noRecordsToExport.tr);
      return;
    }
    final ok = await ShareHelper.shareReport(
      RecordsReport(
        records: tracker.records.toList(),
        rangeFor: tracker.rangeController.rangeFor,
        unit: tracker.unit.value,
        now: DateTime.now(),
      ),
    );
    if (ok) {
      unawaited(LocalNotificationService.onExportUsed());
      LogEventManager.logSettingsExportCsv(tracker.records.length);
    }
  }

  Future<void> shareApp() async {
    if (ShareHelper.isBusy) return;
    LogEventManager.logSettingsShareClick();
    await ShareHelper.shareApp();
  }
}
