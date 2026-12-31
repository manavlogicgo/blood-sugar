import 'dart:developer';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_service/ad_format.dart';
import 'ad_service/ad_label_key.dart';
import 'ad_service/ad_managers/revenue_threshold_manager.dart';
import 'firebase_service.dart';
import 'marketing/meta_service.dart';

/// How the user left a screen.
enum BackSource { button, system }

/// Centralized analytics event manager. Events go to Firebase Analytics through
/// [FirebaseService], which removes health data first.
class LogEventManager {
  LogEventManager._();

  /// Receives every event in tests.
  @visibleForTesting
  static void Function(String name, Map<String, dynamic>? params)? onEvent;

  static void logEvent(String name, [Map<String, dynamic>? parameters]) {
    _logEvent(name, parameters);
  }

  static void _logEvent(String name, [Map<String, dynamic>? parameters]) {
    final trimmed = name.length > 40 ? name.substring(0, 40) : name;
    if (kDebugMode) {
      log(
        '[EVENT] $trimmed${parameters != null ? ' params: $parameters' : ''}',
        name: 'LOGEVENTMANAGER',
      );
    }
    onEvent?.call(trimmed, parameters);
    FirebaseService.logEvent(trimmed, parameters);
  }

  // ── Generic Screen / Click / Back ─────────────────────────────────────────
  static void logScreenView(String screen, [Map<String, dynamic>? params]) {
    FirebaseService.logScreen(screen);
    _logEvent('${screen}_view', params);
  }

  static void logClick(
    String screen,
    String element, [
    Map<String, dynamic>? params,
  ]) =>
      _logEvent('${screen}_${element}_click', params);

  static void logBackClick(
    String screen, {
    BackSource source = BackSource.button,
  }) =>
      _logEvent('${screen}_back_click', {'source': source.name});

  // ── Bottom sheets ─────────────────────────────────────────────────────────
  static void logSheetShow(String sheet) => _logEvent('${sheet}_show');

  // ── Language ──────────────────────────────────────────────────────────────
  static const String firstTimeLanguageSelect =
      'first_time_language_select_click';
  static const String firstTimeLanguageContinue =
      'first_time_language_continue_click';
  static const String settingsLanguageSelect = 'settings_language_select_click';
  static const String settingsLanguageSave = 'settings_language_save_click';

  static void logLanguageSelect({
    required String languageCode,
    required bool isFirstTime,
  }) =>
      _logEvent(
        isFirstTime ? firstTimeLanguageSelect : settingsLanguageSelect,
        {'language': languageCode},
      );

  static void logLanguageSave({
    required String languageCode,
    required bool isFirstTime,
  }) =>
      _logEvent(
        isFirstTime ? firstTimeLanguageContinue : settingsLanguageSave,
        {'language': languageCode},
      );

  // ── Onboarding ────────────────────────────────────────────────────────────
  // The pages log `onboarding_1_view`, `onboarding_1_next_click`,
  // `onboarding_1_skip_click`, ... with the general methods above.
  static void logUnitScreenSelect(String unit) =>
      _logEvent('unit_screen_select_click', {'unit': unit});
  static void logUnitScreenNext(String unit) =>
      _logEvent('unit_screen_next_click', {'unit': unit});

  // ── Home & Navigation ─────────────────────────────────────────────────────
  static const String homeTabChange = 'home_tab_change';
  static void logHomeTabChange({
    required int tabIndex,
    required String tabName,
  }) =>
      _logEvent(homeTabChange, {'tab_index': tabIndex, 'tab_name': tabName});

  // ── Tracker & Record ──────────────────────────────────────────────────────
  static const String trackerAddClick = 'tracker_add_click';
  static const String trackerHistoryClick = 'tracker_history_click';
  static const String trackerFilterClick = 'tracker_filter_click';
  static const String recordSaveClick = 'record_save_click';
  static const String recordUpdateClick = 'record_update_click';
  static const String recordDeleteClick = 'record_delete_click';
  static const String recordUnitToggle = 'record_unit_toggle';
  static const String recordConditionSelect = 'record_condition_select';

  static void logTrackerAddClick() => _logEvent(trackerAddClick);
  static void logTrackerHistoryClick() => _logEvent(trackerHistoryClick);
  static void logTrackerFilterClick(String condition) =>
      _logEvent(trackerFilterClick, {'condition': condition});
  static void logRecordSave({
    required double value,
    required String unit,
    required String condition,
    required String status,
  }) =>
      _logEvent(recordSaveClick, {
        'value': value,
        'unit': unit,
        'condition': condition,
        'status': status,
      });
  static void logRecordUpdate({required String id, required String status}) =>
      _logEvent(recordUpdateClick, {'id': id, 'status': status});
  static void logRecordDelete({required String id}) =>
      _logEvent(recordDeleteClick, {'id': id});
  static void logRecordUnitToggle(String unit) =>
      _logEvent(recordUnitToggle, {'unit': unit});
  static void logRecordConditionSelect(String condition) =>
      _logEvent(recordConditionSelect, {'condition': condition});

  // ── Target Range ──────────────────────────────────────────────────────────
  static const String targetRangeToggle = 'target_range_toggle';
  static const String targetRangeUpdate = 'target_range_update';

  static void logTargetRangeToggle({
    required String condition,
    required bool enabled,
  }) =>
      _logEvent(targetRangeToggle, {'condition': condition, 'enabled': enabled});
  static void logTargetRangeUpdate(String condition) =>
      _logEvent(targetRangeUpdate, {'condition': condition});

  // ── Info / Articles ───────────────────────────────────────────────────────
  static const String articleOpenClick = 'article_open_click';
  static void logArticleOpen({required String id, required String title}) =>
      _logEvent(articleOpenClick, {'article_id': id, 'title': title});

  // ── Settings ──────────────────────────────────────────────────────────────
  static const String settingsExportCsv = 'settings_export_csv';
  static const String settingsUnitChange = 'settings_unit_change';
  static const String settingsShareClick = 'settings_share_click';
  static const String settingsRateClick = 'settings_rate_click';
  static const String feedbackSubmitClick = 'feedback_submit_click';

  static void logSettingsExportCsv(int count) =>
      _logEvent(settingsExportCsv, {'count': count});
  static void logSettingsUnitChange(String unit) =>
      _logEvent(settingsUnitChange, {'unit': unit});
  static void logThemeChange(String theme) =>
      _logEvent('theme_change', {'theme': theme});
  static void logSettingsShareClick() => _logEvent(settingsShareClick);
  static void logSettingsRateClick() => _logEvent(settingsRateClick);
  /// [rating] when the user came from the rate us sheet.
  static void logFeedbackSubmit({required String topic, int? rating}) =>
      _logEvent(feedbackSubmitClick, {'topic': topic, 'rating': ?rating});

  // ── Paywall & Offer Dialog ────────────────────────────────────────────────
  /// `paywall_plan_select`, `paywall_purchase_success`, ... Plan events get
  /// `PremiumController.planDetails`.
  static void logPaywall(String action, [Map<String, dynamic>? params]) {
    _logEvent('paywall_$action', params);
    final own = _ownPaywallEvents[action];
    final entry = params?['paywall_source'];
    if (own != null && entry != null) {
      _logEvent('${entry}_paywall_$own', params);
    }
  }

  /// Also sent under a name of its own for each way to the paywall:
  /// `onboarding_paywall_close`, `reopen_paywall_purchase`, ...
  static const _ownPaywallEvents = {
    'plan_select': 'plan_select',
    'continue_click': 'continue',
    'close_click': 'close',
    'purchase_success': 'purchase',
  };

  /// `onboarding_paywall_show`, `reopen_paywall_show`, `inapp_paywall_show`.
  static void logPaywallShow(String entry, [Map<String, dynamic>? params]) =>
      _logEvent('${entry}_paywall_show', params);

  static void logOfferDialog(String action, [Map<String, dynamic>? params]) =>
      _logEvent('offer_dialog_$action', params);

  /// Every purchase, also a free trial, where [amount] is 0. It is null when
  /// Google Play no longer tells the price.
  ///
  /// There is no GA4 `purchase` event on purpose: Firebase logs
  /// `in_app_purchase` by itself, and both together count the money twice.
  static void logPurchaseSuccess({
    required String planId,
    required String productId,
    required String purchaseType,
    required double? amount,
    required String? currency,
    required bool isTrial,
    required String source,
  }) {
    final params = {
      'plan_id': planId,
      'product_id': productId,
      'purchase_type': purchaseType,
      'coins': 0, // The app sells no coins.
      'is_trial': isTrial,
      'source': source,
    };
    if (amount == null || currency == null) {
      _logEvent('purchase_success', params);
      return;
    }
    onEvent?.call(
      'purchase_success',
      {...params, 'value': amount, 'currency': currency},
    );
    FirebaseService.logRevenue(
      'purchase_success',
      value: amount,
      currency: currency,
      params: params,
    );
  }

  // ── Rate Us Sheet ─────────────────────────────────────────────────────────
  static const String rateUsSheetShow = 'rate_us_sheet_show';
  static const String rateUsStarSelect = 'rate_us_star_select';
  static const String rateUsSubmitClick = 'rate_us_submit_click';

  static void logRateUsSheetShow() => _logEvent(rateUsSheetShow);
  static void logRateUsStarSelect(int stars) =>
      _logEvent(rateUsStarSelect, {'star_count': stars});
  static void logRateUsSubmit(int stars) =>
      _logEvent(rateUsSubmitClick, {'star_count': stars});

  // ── Ads ───────────────────────────────────────────────────────────────────
  // Every step of an ad is logged on three levels:
  //   1. Format     inter_ad_show, native_ad_click, banner_ad_load, ...
  //   2. Placement  {placement}_ad_load / _show / _click / _close / _failed /
  //                 _show_failed, e.g. onboarding_1_ad_show
  //   3. Common     ad_load, ad_show, ad_close, ad_failed, ad_show_failed,
  //                 ads_click
  // plus track_ad_request, track_ad_matched_request and, with the revenue,
  // ad_impression. Splash, language and onboarding also have events by format,
  // e.g. splash_interstitial_show, onboarding_native_ad_click.

  /// Back button (`history_back`) whose ad is being handled, sent as
  /// `button_key`.
  static String? adButtonKey;

  static Map<String, dynamic> _adParams(String adLabel, AdFormat format) => {
        'ad_label': adLabel,
        'ad_format': format.label,
        if (adLabel == ADLabelKey.backHomeButtonAd) 'button_key': ?adButtonKey,
      };

  /// `history_bottom_ad` -> `history_bottom`, `uninstall_reason_native` ->
  /// `uninstall_reason`: event names have a limit of 40 characters.
  static String _placementKey(String adLabel) =>
      adLabel.replaceFirst(RegExp(r'_(ad|native)$'), '');

  static String? _screenAdPrefix(String adLabel, AdFormat format) {
    if (adLabel == ADLabelKey.splashStart) {
      return switch (format) {
        AdFormat.interstitial => 'splash_interstitial',
        AdFormat.appOpen => 'splash_app_open',
        AdFormat.native => 'splash_full_native_ad',
        AdFormat.banner => null,
      };
    }
    if (format != AdFormat.native) return null;
    if (adLabel == ADLabelKey.languageScreen) return 'language_native_ad';
    if (adLabel.startsWith('onboarding_')) return 'onboarding_native_ad';
    return null;
  }

  static void _logAd(
    String adLabel,
    AdFormat format,
    String action, {
    String? formatAction,
    String? error,
  }) {
    final params = {..._adParams(adLabel, format), 'error': ?error};
    final own = formatAction ?? action;
    _logEvent('${format.eventPrefix}_ad_$own', params);
    _logEvent('${_placementKey(adLabel)}_ad_$action', params);
    if (_screenAdPrefix(adLabel, format) case final prefix?) {
      _logEvent('${prefix}_$own', params);
    }
    // The common click event is ads_click, which has more details.
    if (action != 'click') _logEvent('ad_$action', params);
  }

  static void trackAdRequest(String adLabel, AdFormat format, String unitId) {
    final params = {
      ..._adParams(adLabel, format),
      'ad_platform': 'Admob',
      'ad_unit_id': unitId,
    };
    _logEvent('track_ad_request', params);
    if (adLabel == ADLabelKey.splashStart) {
      _logEvent('${_placementKey(adLabel)}_ad_request', params);
    }
  }

  static void trackAdMatchedRequest(String adLabel, AdFormat format, Ad ad) =>
      _logEvent('track_ad_matched_request', {
        ..._adParams(adLabel, format),
        'ad_platform': 'Admob',
        'ad_unit_id': ad.adUnitId,
        'ad_source': _source(ad)?.adSourceName ?? 'unknown',
        'ad_source_unit_id': _source(ad)?.adSourceId ?? '',
      });

  static AdapterResponseInfo? _source(Ad ad) =>
      ad.responseInfo?.loadedAdapterResponseInfo;

  static Map<String, dynamic> _adDetails(
    String adLabel,
    AdFormat format,
    Ad ad,
  ) =>
      {
        ..._adParams(adLabel, format),
        'ad_screen_name': adLabel,
        'ad_platform': 'Admob',
        'ad_unit_id': ad.adUnitId,
        'ad_source': _source(ad)?.adSourceName ?? 'unknown',
        'network': ad.responseInfo?.mediationAdapterClassName ?? 'unknown',
      };

  static void logAdLoad(String adLabel, AdFormat format) =>
      _logAd(adLabel, format, 'load');

  static void logAdFailed(
    String adLabel,
    AdFormat format,
    LoadAdError error,
  ) =>
      _logAd(
        adLabel,
        format,
        'failed',
        formatAction: 'fail_to_load',
        error: '${error.code}: ${error.message}',
      );

  static void logAdShow(String adLabel, AdFormat format) =>
      _logAd(adLabel, format, 'show');

  static void logAdShowFailed(String adLabel, AdFormat format, String error) =>
      _logAd(adLabel, format, 'show_failed', error: error);

  static void logAdClose(String adLabel, AdFormat format) =>
      _logAd(adLabel, format, 'close');

  static void logAdClick(String adLabel, AdFormat format, Ad ad) {
    _logAd(adLabel, format, 'click');
    _logEvent('ads_click', _adDetails(adLabel, format, ad));
  }

  /// From AdMob's paid event: a counted impression and what it earned.
  static void logPaidAdEvent(
    String adLabel,
    AdFormat format,
    Ad ad, {
    required double revenue,
    required PrecisionType precision,
    required String currency,
  }) {
    final params = {
      ..._adDetails(adLabel, format, ad),
      'precision': precision.index,
    };
    onEvent?.call('ad_impression', params);
    MetaService.logAdImpression(
      revenue: revenue,
      currency: currency,
      adFormat: format.label,
      adLabel: adLabel,
      adUnitId: ad.adUnitId,
      network: params['network'] as String,
      adSource: params['ad_source'] as String,
    );
    FirebaseService.logRevenue(
      'ad_impression',
      value: revenue,
      currency: currency,
      params: params,
    );
    if (RevenueThresholdManager.add(revenue, format)
        case (:final event, :final value, :final params)) {
      onEvent?.call(event, {...params, 'value': value, 'currency': currency});
      FirebaseService.logRevenue(
        event,
        value: value,
        currency: currency,
        params: params,
      );
    }
  }
}
