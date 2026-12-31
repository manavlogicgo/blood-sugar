import 'dart:convert';

import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';

import '../data/models/blood_sugar_article_model.dart';
import '../data/models/default_notification_config.dart';
import '../data/models/firebase_ad_config_model.dart';
import '../data/models/language_model.dart';
import '../data/models/notification_config_model.dart';
import '../data/models/paywall_config_model.dart';
import '../data/models/paywall_flow_model.dart';
import '../data/models/rate_us_config_model.dart';
import '../data/models/update_config_model.dart';
import 'firebase_service.dart';
import 'marketing/attribution_service.dart';

/// Settings from Firebase Remote Config, separate for organic, meta and
/// marketing users (`organic_ads_v1_0_1`, `meta_ads_v1_0_1`, ...).
///
/// The app works without any of them: missing values use the defaults of the
/// models. All keys are in remote_config/remote_config_template.json.
class RemoteConfigService {
  RemoteConfigService._();

  static const _version = 'v1_0_1';
  static const _testAds = 'test_ads';

  static bool _ready = false;
  static final _cache = <String, (String, Object)>{};

  /// Used instead of Firebase in tests, by full key.
  @visibleForTesting
  static Map<String, String> testValues = {};

  /// `flutter run` reads `test_ads` first, so that ads can be tried without
  /// touching the live keys. Release builds never read it.
  static FirebaseAdConfigModel get ads =>
      kDebugMode && _raw(_testAds).isNotEmpty
          ? _readKey(_testAds, FirebaseAdConfigModel.fromJson)
          : _read('ads', FirebaseAdConfigModel.fromJson);

  static PaywallFlowConfig get paywallFlow =>
      _read('paywall_flow', PaywallFlowConfig.fromJson);

  static PaywallConfig get paywall =>
      _read('paywall_config', PaywallConfig.fromJson);

  /// The key [paywall] is read from, for events.
  static String get paywallKey =>
      '${AttributionService.source.name}_paywall_config_$_version';

  static OfferConfig get offer =>
      _read('offer_dialog_config', OfferConfig.fromJson);

  /// The same for every source.
  static RateUsConfig get rateUs =>
      _readKey('rate_us_config', RateUsConfig.fromJson);

  /// The same for every source.
  static UpdateConfig get update =>
      _readKey('update_config', UpdateConfig.fromJson);

  /// Local notifications, the same for every source.
  static NotificationSettingsConfig get notifSettings =>
      _readNotification('notif_settings', NotificationSettingsConfig.fromJson);

  static DailyRecordConfig get notifDailyRecord =>
      _readNotification('notif_daily_record', DailyRecordConfig.fromJson);

  static ExportReportConfig get notifExportReport =>
      _readNotification('notif_export_report', ExportReportConfig.fromJson);

  static PaywallCloseConfig get notifPaywallClose =>
      _readKey('notif_paywall_close', PaywallCloseConfig.fromJson);

  /// Whether [notifPaywallClose] has arrived: the app has no values for it.
  static bool get hasNotifPaywallClose =>
      _raw('notif_paywall_close').isNotEmpty;

  static InactiveUserConfig get notifInactiveUser =>
      _readNotification('notif_inactive_user', InactiveUserConfig.fromJson);

  /// Languages to offer, in order. `list_language` has a value per country,
  /// chosen by Firebase; the same for every source.
  static List<LanguageModel> get languages =>
      LanguageModel.ordered(_raw('list_language'));

  /// Info & Knowledge for the app language [code], from `articles_en`,
  /// `articles_hi`, ... The same for every source.
  static ArticleLibrary articlesIn(String code) {
    ArticlesConfig read(String language) =>
        _readKey('articles_$language', ArticlesConfig.fromJson);
    return ArticleLibrary(read(code), read('en'));
  }

  /// Ad revenue for one event of `RevenueThresholdManager`. One plain number,
  /// such as 0.01; the same for every source.
  static double get revenueMilestone {
    final amount = double.tryParse(_raw('repeatable_lifetime_revenue_values'));
    return amount != null && amount.isFinite && amount > 0 ? amount : 0.01;
  }

  /// Loads the values saved by the last [refresh].
  static Future<void> init() async {
    if (!FirebaseService.isReady) return;
    try {
      final config = FirebaseRemoteConfig.instance;
      await config.ensureInitialized();
      await config.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          // A published change is there at the next start of the app.
          minimumFetchInterval: Duration.zero,
        ),
      );
      _ready = true;
    } catch (e) {
      debugPrint('[RemoteConfig] init failed: $e');
    }
  }

  /// Counts answers of Firebase. One can come after splash has moved on.
  static final updates = ValueNotifier<int>(0);

  /// Firebase has answered since the app was started.
  static bool _answered = false;

  /// Used instead of Firebase in tests.
  @visibleForTesting
  static Future<void> Function()? testFetch;

  @visibleForTesting
  static void resetForTest() {
    testValues = {};
    testFetch = null;
    _answered = false;
  }

  /// Tries again when Firebase did not answer at the start.
  static Future<void> refreshIfMissed() async {
    if (!_answered) await refresh();
  }

  /// Downloads the latest values. Never throws.
  static Future<void> refresh() async {
    if (!_ready && testFetch == null) return;
    try {
      await (testFetch ?? FirebaseRemoteConfig.instance.fetchAndActivate)();
      _answered = true;
      updates.value++;
    } catch (e) {
      debugPrint('[RemoteConfig] fetch failed: $e');
    }
  }

  static String _raw(String key) => _ready
      ? FirebaseRemoteConfig.instance.getString(key)
      : testValues[key] ?? '';

  static T _read<T extends Object>(
    String name,
    T Function(Map<String, dynamic>) parse,
  ) =>
      _readKey('${AttributionService.source.name}_${name}_$_version', parse);

  static T _readNotification<T extends Object>(
    String key,
    T Function(Map<String, dynamic>) parse,
  ) =>
      _readKey(key, parse, fallback: defaultNotificationConfig[key]!);

  /// [fallback] is for a missing or broken value.
  static T _readKey<T extends Object>(
    String key,
    T Function(Map<String, dynamic>) parse, {
    Map<String, dynamic> fallback = const {},
  }) {
    final raw = _raw(key);
    final cached = _cache[key];
    if (cached != null && cached.$1 == raw) return cached.$2 as T;

    Object? json;
    if (raw.isNotEmpty) {
      try {
        json = jsonDecode(raw);
      } catch (e) {
        debugPrint('[RemoteConfig] $key is not valid JSON: $e');
      }
    }
    final value = parse(json is Map<String, dynamic> ? json : fallback);
    _cache[key] = (raw, value);
    return value;
  }
}
