import 'dart:io';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../constant/app_constant.dart';
import '../data/models/blood_sugar_record_model.dart';
import '../services/ad_service/ad_services.dart';

class ShareHelper {
  ShareHelper._();

  static Future<void> shareApp() async {
    ADService.suppressBackgroundOpenAdFor();
    await Share.share(shareTextWithLink());
  }

  static Future<bool> exportRecordsAsCsv({
    required List<BloodSugarRecordModel> records,
    required String unit,
  }) async {
    if (records.isEmpty) return false;
    final buffer = StringBuffer();
    buffer.writeln('Date,Time,Value,Unit,Condition,Note');
    final dateFmt = DateFormat('yyyy-MM-dd');
    final timeFmt = DateFormat('HH:mm');
    for (final r in records) {
      final combined = [
        if (r.tags.isNotEmpty) r.tags.join(', '),
        if (r.note.trim().isNotEmpty) r.note.trim(),
      ].join(' | ');
      final safeNote = combined.replaceAll('"', '""');
      buffer.writeln(
        '${dateFmt.format(r.dateTime)},'
        '${timeFmt.format(r.dateTime)},'
        '${r.formattedValue(unit)},'
        '$unit,'
        '"${r.condition.key}",'
        '"$safeNote"',
      );
    }

    final dir = await getTemporaryDirectory();
    final fileName = 'My Blood Sugar (${dateFmt.format(DateTime.now())}).csv';
    final file = File('${dir.path}/$fileName');
    await file.writeAsString(buffer.toString());

    ADService.suppressBackgroundOpenAdFor();
    await Share.shareXFiles([XFile(file.path)], subject: fileName);
    return true;
  }
}
