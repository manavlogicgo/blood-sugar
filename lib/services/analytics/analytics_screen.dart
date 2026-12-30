/// Screen keys for analytics. Each key produces:
///   `{key}_view`       — when the screen opens
///   `{key}_back_click` — when the user goes back (button or system)
abstract final class AnalyticsScreen {
  // ── Launch ──────────────────────────────────────────────────────────────
  static const String splash = 'splash';
  static const String firstTimeLanguage = 'first_time_language';
  static const String settingsLanguage = 'settings_language';
  static const String onboardingUnit = 'onboarding_unit';

  // ── Home & tabs ─────────────────────────────────────────────────────────
  static const String home = 'home';
  static const String tracker = 'tracker';
  static const String info = 'info';
  static const String settings = 'settings';

  // ── Tracker & Record Flows ──────────────────────────────────────────────
  static const String history = 'history';
  static const String addRecord = 'add_record';
  static const String editRecord = 'edit_record';
  static const String editTargetRange = 'edit_target_range';

  // ── Info & Settings ─────────────────────────────────────────────────────
  static const String articleDetail = 'article_detail';
  static const String unit = 'unit';
  static const String feedback = 'feedback';
}
