import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../utils/pref_service.dart';
import '../firebase_service.dart';

/// Where the user came from. The names are the prefixes of the Remote Config
/// keys, so do not rename them.
enum InstallSource {
  /// Found the app on their own.
  organic,

  /// Facebook / Instagram ad.
  meta,

  /// Google Ads or another paid campaign.
  marketing,
}

/// Finds out once per install which campaign, if any, brought the user.
class AttributionService {
  AttributionService._();

  static const _channel = MethodChannel('blood_sugar_tracker/install_referrer');

  /// `flutter run --dart-define=INSTALL_SOURCE=meta` tries a flow in debug.
  static const _debugSource = String.fromEnvironment('INSTALL_SOURCE');

  @visibleForTesting
  static InstallSource? testSource;

  /// Google Play has not answered yet and nothing is saved.
  static bool _unresolved = false;

  static InstallSource get source {
    if (testSource != null) return testSource!;
    // Debug installs have no referrer: organic unless chosen above.
    if (!kReleaseMode) {
      return InstallSource.values.asNameMap()[_debugSource] ??
          InstallSource.organic;
    }
    return _saved ??
        // A paid user must not lose the campaign flow because the phone is
        // slow. Nothing is saved for this guess.
        (_unresolved ? InstallSource.marketing : InstallSource.organic);
  }

  static InstallSource? get _saved => InstallSource.values
      .asNameMap()[PrefService.getString(PrefService.installSource)];

  /// Asks Google Play until it has answered once. Never throws.
  static Future<void> resolve() async {
    if (defaultTargetPlatform != TargetPlatform.android || _saved != null) {
      return;
    }
    _unresolved = true;
    // A late answer is still saved, for the next screens and launches.
    final answer = _ask();
    await answer.timeout(const Duration(seconds: 3), onTimeout: () {});
  }

  static Future<void> _ask() async {
    try {
      final referrer =
          await _channel.invokeMethod<String>('getInstallReferrer') ?? '';
      final found = sourceOf(referrer);
      await PrefService.setValue(PrefService.installSource, found.name);
      _unresolved = false;
      FirebaseService.setUserProperty('install_source', found.name);
      debugPrint('[Attribution] ${found.name} ($referrer)');
    } catch (e) {
      // Asked again on the next launch.
      debugPrint('[Attribution] no answer: $e');
    }
  }

  static const _metaSources = {'fb', 'meta', 'ig', 'an', 'fb_ads', 'meta_ads'};
  static const _googleSources = {
    'google_ads',
    'googleads',
    'google-ads',
    'adwords',
    'googleadwords_int',
  };
  static const _paidMediums = {
    'cpc',
    'paid',
    'ppc',
    'paid_social',
    'paidsocial',
    'cpi',
    'display',
  };

  /// Reads a Play referrer such as `utm_source=google-play&utm_medium=organic`.
  @visibleForTesting
  static InstallSource sourceOf(String referrer) {
    final params = _params(referrer);
    final source = params['utm_source'] ?? '';
    final medium = params['utm_medium'] ?? '';

    if (params.containsKey('fbclid')) return InstallSource.meta;
    // Before the organic check: ad installs can carry utm_medium=organic too.
    if (const ['gclid', 'gbraid', 'wbraid'].any(params.containsKey)) {
      return InstallSource.marketing;
    }
    if (medium == 'organic' || source == 'google-play') {
      return InstallSource.organic;
    }
    if (_metaSources.contains(source) ||
        source.contains('facebook') ||
        source.contains('instagram')) {
      return InstallSource.meta;
    }
    if (_googleSources.contains(source) || _paidMediums.contains(medium)) {
      return InstallSource.marketing;
    }
    return InstallSource.organic;
  }

  static Map<String, String> _params(String referrer) {
    // Some links arrive encoded as a whole.
    final text = referrer.contains('=') ? referrer : _decode(referrer);
    return {
      for (final pair in text.split('&'))
        if (pair.indexOf('=') case final i when i > 0)
          _decode(pair.substring(0, i))
              .trim()
              .toLowerCase(): _decode(pair.substring(i + 1))
              .trim()
              .toLowerCase(),
    };
  }

  static String _decode(String value) {
    try {
      return Uri.decodeQueryComponent(value);
    } catch (_) {
      return value;
    }
  }
}
