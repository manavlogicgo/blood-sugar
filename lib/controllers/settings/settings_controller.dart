import 'package:get/get.dart';

import '../../constant/app_strings.dart';
import '../../routes/app_routes.dart';
import '../../services/log_event_manager.dart';
import '../../utils/app_toast.dart';
import '../../utils/share_helper.dart';
import '../premium/premium_controller.dart';
import '../tracker/tracker_controller.dart';

class SettingsController extends GetxController {
  TrackerController get tracker => Get.find<TrackerController>();

  /// Premium only on Android; remove this check to make export free again.
  Future<void> exportCsv() async {
    LogEventManager.logClick('settings', 'export');
    if (Get.find<PremiumController>().isLocked) {
      Get.toNamed(AppRoutes.paywall);
      return;
    }
    if (tracker.records.isEmpty) {
      AppToast.show(AppStrings.noRecordsToExport.tr);
      return;
    }
    final ok = await ShareHelper.exportRecordsAsCsv(
      records: tracker.records,
      unit: tracker.unit.value,
    );
    if (ok) {
      LogEventManager.logSettingsExportCsv(tracker.records.length);
    }
  }

  Future<void> shareApp() async {
    LogEventManager.logSettingsShareClick();
    await ShareHelper.shareApp();
  }
}
