import 'dart:convert';

import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';

import '../data/models/firebase_ad_config_model.dart';
import '../data/models/language_model.dart';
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

  /// Languages to offer, in order. `list_language` has a value per country,
  /// chosen by Firebase; the same for every source.
  static List<LanguageModel> get languages =>
      LanguageModel.ordered(_raw('list_language'));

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
          minimumFetchInterval: kDebugMode
              ? Duration.zero
              : const Duration(hours: 1),
        ),
      );
      _ready = true;
    } catch (e) {
      debugPrint('[RemoteConfig] init failed: $e');
    }
  }

  /// Downloads the latest values. Never throws.
  static Future<void> refresh() async {
    if (!_ready) return;
    try {
      await FirebaseRemoteConfig.instance.fetchAndActivate();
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

  static T _readKey<T extends Object>(
    String key,
    T Function(Map<String, dynamic>) parse,
  ) {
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
    final value = parse(json is Map<String, dynamic> ? json : const {});
    _cache[key] = (raw, value);
    return value;
  }
}
