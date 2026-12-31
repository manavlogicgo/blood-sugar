import 'dart:async';
import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../constant/app_constant.dart';
import '../constant/app_strings.dart';
import '../services/ad_service/ad_services.dart';
import 'records_report.dart';

class ShareHelper {
  ShareHelper._();

  static bool _busy = false;

  /// True from a tap until the share sheet is closed: more taps do nothing.
  static bool get isBusy => _busy;

  /// Opens one share sheet at a time.
  static Future<bool> _once(Future<bool> Function() share) async {
    if (_busy) return false;
    _busy = true;
    // Some phones never tell that the sheet was closed; coming back to the app
    // does.
    final returned = Completer<bool>();
    var left = false;
    final lifecycle = AppLifecycleListener(
      onInactive: () => left = true,
      onResume: () {
        if (left && !returned.isCompleted) returned.complete(true);
      },
    );
    try {
      return await Future.any([share(), returned.future]);
    } catch (e) {
      debugPrint('[Share] $e');
      return false;
    } finally {
      lifecycle.dispose();
      _busy = false;
    }
  }

  static Future<bool> shareApp() => _once(() async {
        ADService.suppressBackgroundOpenAdFor();
        await Share.share(shareTextWithLink(), subject: appName);
        return true;
      });

  /// The report as a file, with a text and the link of the app.
  static Future<bool> shareReport(RecordsReport report) => _once(() async {
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/${report.fileName}');
        await file.writeAsString(report.build());
        ADService.suppressBackgroundOpenAdFor();
        await Share.shareXFiles(
          [XFile(file.path, mimeType: 'text/csv')],
          subject: AppStrings.reportTitle.tr,
          text: shareTextWithLink(
            AppStrings.exportShareText.trParams({'app': appName}),
          ),
        );
        return true;
      });
}
