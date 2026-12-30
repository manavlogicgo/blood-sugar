import 'dart:developer';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// How the user left a screen.
enum BackSource { button, system }

/// Centralized analytics event manager (offline-safe, no backend required).
/// Ready to forward to Firebase Analytics / Meta SDK when configured.
class LogEventManager {
  LogEventManager._();

  static NavigatorObserver? get observer => null;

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
  }

  // ── Generic Screen / Click / Back ─────────────────────────────────────────
  static void logScreenView(String screen, [Map<String, dynamic>? params]) =>
      _logEvent('${screen}_view', params);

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

  // ── Splash ────────────────────────────────────────────────────────────────
  static const String splashView = 'splash_view';
  static void logSplashView() => _logEvent(splashView);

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
        {'language_code': languageCode},
      );

  static void logLanguageSave({
    required String languageCode,
    required bool isFirstTime,
  }) =>
      _logEvent(
        isFirstTime ? firstTimeLanguageContinue : settingsLanguageSave,
        {'language_code': languageCode},
      );

  // ── Onboarding ────────────────────────────────────────────────────────────
  static const String onboardingUnitSelect = 'onboarding_unit_select_click';
  static const String onboardingNextClick = 'onboarding_next_click';

  static void logOnboardingUnitSelect(String unit) =>
      _logEvent(onboardingUnitSelect, {'unit': unit});
  static void logOnboardingNextClick(String unit) =>
      _logEvent(onboardingNextClick, {'unit': unit});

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
  static const String settingsFeedbackSubmit = 'settings_feedback_submit';

  static void logSettingsExportCsv(int count) =>
      _logEvent(settingsExportCsv, {'count': count});
  static void logSettingsUnitChange(String unit) =>
      _logEvent(settingsUnitChange, {'unit': unit});
  static void logSettingsShareClick() => _logEvent(settingsShareClick);
  static void logSettingsRateClick() => _logEvent(settingsRateClick);
  static void logSettingsFeedbackSubmit() =>
      _logEvent(settingsFeedbackSubmit);

  // ── Rate Us Sheet ─────────────────────────────────────────────────────────
  static const String rateUsSheetShow = 'rate_us_sheet_show';
  static const String rateUsStarSelect = 'rate_us_star_select';
  static const String rateUsSubmitClick = 'rate_us_submit_click';

  static void logRateUsSheetShow() => _logEvent(rateUsSheetShow);
  static void logRateUsStarSelect(int stars) =>
      _logEvent(rateUsStarSelect, {'stars': stars});
  static void logRateUsSubmit(int stars) =>
      _logEvent(rateUsSubmitClick, {'stars': stars});

  // ── Ads ───────────────────────────────────────────────────────────────────
  static void logAdShown({required String placement, required String type}) =>
      _logEvent('ad_shown', {'placement': placement, 'type': type});
  static void logAdClicked({required String placement, required String type}) =>
      _logEvent('ad_clicked', {'placement': placement, 'type': type});
  static void logAdFailed({
    required String placement,
    required String type,
    String? error,
  }) =>
      _logEvent('ad_failed', {
        'placement': placement,
        'type': type,
        'error': ?error,
      });
}
