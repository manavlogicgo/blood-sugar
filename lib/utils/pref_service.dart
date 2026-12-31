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
  static const String isDarkTheme = 'is_dark_theme';

  // ── Blood Sugar Preferences & Local Data ──────────────────────────────────
  static const String bloodSugarUnit = 'blood_sugar_unit'; // 'mg/dL' | 'mmol/l'
  static const String savedRecords = 'saved_blood_sugar_records_v1';
  static const String savedTargetRanges = 'saved_target_ranges_v1';
  static const String savedNoteTags = 'saved_note_tags_v1';
  static const String lastFilterCondition = 'last_filter_condition';

  // ── Premium ───────────────────────────────────────────────────────────────
  static const String isPremium = 'is_premium';

  /// When Google Play last said so, in milliseconds.
  static const String premiumConfirmedAt = 'premium_confirmed_at';
  /// JSON of what the user was about to buy, for the purchase events.
  static const String startedPurchase = 'started_purchase';

  /// Purchase whose events were sent last.
  static const String reportedPurchase = 'reported_purchase';
  static const String paywallCloseAdShown = 'paywall_close_ad_shown';

  /// Name of an `InstallSource`; empty until Google Play has answered.
  static const String installSource = 'install_source';

  static const String isNotificationAsked = 'is_notification_asked';

  /// JSON of `NotificationState`.
  static const String notificationState = 'notification_state';

  // ── Rate Us ───────────────────────────────────────────────────────────────
  static const String rateUsSaveCount = 'rate_us_save_count';
  static const String rateUsHasHighRated = 'rate_us_has_high_rated';
  static const String rateUsHasLowRated = 'rate_us_has_low_rated';

  // ── App update ────────────────────────────────────────────────────────────
  /// Version code of the soft update the user said no to.
  static const String softUpdateRefused = 'soft_update_refused';

  /// `<kind>|<version before>` of the update that was offered last.
  static const String offeredUpdate = 'offered_update';

  // ── Ads ───────────────────────────────────────────────────────────────────
  static const String interDailyCount = 'inter_daily_count';
  static const String interDailyDate = 'inter_daily_date';
  static const String adRevenueToday = 'ad_revenue_today';
  static const String adRevenueDate = 'ad_revenue_date';
  static const String isDeviceInfoLogged = 'is_device_info_logged';
  static const String adRevenueLifetime = 'ad_revenue_lifetime';

  /// Followed by the name of an `AdFormat`.
  static const String paidAdCount = 'paid_ad_count_';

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
    final limit = RemoteConfigService.ads.firstTimeUserOpenCount;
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
