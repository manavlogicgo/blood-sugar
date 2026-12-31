import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import '../localization/app_translations.dart';

/// Dates in the language of the app.
class AppDate {
  AppDate._();

  static final String Function(String locale) _prepare = () {
    initializeDateFormatting();
    // The numbers of the app are 0-9 in Arabic too.
    DateFormat.useNativeDigitsByDefaultFor('ar', false);
    return (String locale) => locale;
  }();

  static String get _locale =>
      _prepare(AppTranslations.codeOf(Get.locale));

  /// Dec 30
  static DateFormat get monthDay => DateFormat.MMMd(_locale);

  /// Dec 2026
  static DateFormat get monthYear => DateFormat.yMMM(_locale);

  /// Dec 30, 2026
  static DateFormat get full => DateFormat.yMMMd(_locale);

  /// Wed
  static DateFormat get weekday => DateFormat.E(_locale);

  /// Dec 30, 18:01
  static String dateTime(DateTime date) =>
      '${monthDay.format(date)}, ${DateFormat('HH:mm').format(date)}';
}
