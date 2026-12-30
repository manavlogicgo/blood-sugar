import 'package:shared_preferences/shared_preferences.dart';
import '../services/remote_config_service.dart';

class PrefService {
  static SharedPreferences? _prefs;

  // ── Onboarding & App State ────────────────────────────────────────────────
  static const String selectedLanguageCode = 'selected_language_code';
  static const String isLanguageDone = 'is_language_done';
  static const String isIntroDone = 'is_intro_done';
  static const String isFirstTime = 'is_first_time';
  static const String appOpenCount = 'app_open_count';

  // ── Blood Sugar Preferences & Local Data ──────────────────────────────────
  static const String bloodSugarUnit = 'blood_sugar_unit'; // 'mg/dL' | 'mmol/l'
  static const String savedRecords = 'saved_blood_sugar_records_v1';
  static const String savedTargetRanges = 'saved_target_ranges_v1';
  static const String savedNoteTags = 'saved_note_tags_v1';
  static const String lastFilterCondition = 'last_filter_condition';
  static const String localBackupJson = 'local_backup_json_v1';
  static const String lastBackupTime = 'last_backup_time_v1';

  // ── Rate Us ───────────────────────────────────────────────────────────────
  static const String rateUsSaveCount = 'rate_us_save_count';
  static const String rateUsHasHighRated = 'rate_us_has_high_rated';

  // ── Ads ───────────────────────────────────────────────────────────────────
  static const String interDailyCount = 'inter_daily_count';
  static const String interDailyDate = 'inter_daily_date';

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  static Future<void> recordAppOpen() async {
    if (!containsKey(appOpenCount)) {
      final existingUser = getBool(isIntroDone, defaultValue: false);
      await setValue(appOpenCount, existingUser ? 999 : 1);
      return;
    }
    await setValue(appOpenCount, getInt(appOpenCount) + 1);
  }

  static bool get isFirstTimeAdUser {
    final limit = RemoteConfigService.firstTimeUserOpenCount;
    return getInt(appOpenCount, defaultValue: 1) <= limit;
  }

  static bool containsKey(String key) => _prefs?.containsKey(key) ?? false;

  static String getString(String key, {String defaultValue = ''}) =>
      _prefs?.getString(key) ?? defaultValue;

  static bool getBool(String key, {bool defaultValue = false}) =>
      _prefs?.getBool(key) ?? defaultValue;

  static int getInt(String key, {int defaultValue = 0}) =>
      _prefs?.getInt(key) ?? defaultValue;

  static double getDouble(String key, {double defaultValue = 0.0}) =>
      _prefs?.getDouble(key) ?? defaultValue;

  static List<String> getStringList(String key) =>
      _prefs?.getStringList(key) ?? const [];

  static Future<bool> setValue(String key, dynamic value) async {
    if (_prefs == null) return false;
    if (value is String) return _prefs!.setString(key, value);
    if (value is bool) return _prefs!.setBool(key, value);
    if (value is int) return _prefs!.setInt(key, value);
    if (value is double) return _prefs!.setDouble(key, value);
    if (value is List<String>) return _prefs!.setStringList(key, value);
    return false;
  }

  static Future<bool> remove(String key) async =>
      await _prefs?.remove(key) ?? false;

  static Future<bool> clear() async => await _prefs?.clear() ?? false;
}
