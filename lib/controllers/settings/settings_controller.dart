import 'dart:convert';
import 'package:get/get.dart';

import '../../constant/app_strings.dart';
import '../../services/log_event_manager.dart';
import '../../utils/app_toast.dart';
import '../../utils/pref_service.dart';
import '../../utils/share_helper.dart';
import '../tracker/tracker_controller.dart';

class SettingsController extends GetxController {
  final lastBackupLabel = ''.obs;

  TrackerController get tracker => Get.find<TrackerController>();

  @override
  void onInit() {
    super.onInit();
    lastBackupLabel.value = PrefService.getString(PrefService.lastBackupTime);
  }

  Future<void> backupLocally() async {
    final snapshot = jsonEncode({
      'savedAt': DateTime.now().toIso8601String(),
      'unit': tracker.unit.value,
      'records': tracker.records.map((e) => e.toJson()).toList(),
    });
    await PrefService.setValue(PrefService.localBackupJson, snapshot);
    final stamp = DateTime.now().toLocal().toString().split('.').first;
    await PrefService.setValue(PrefService.lastBackupTime, stamp);
    lastBackupLabel.value = stamp;
    AppToast.show(AppStrings.backupRestoredLocal.tr);
  }

  Future<void> exportCsv() async {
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
