/// Screen keys for analytics. Each key produces:
///   `{key}_view`       — when the screen opens
///   `{key}_back_click` — when the user goes back (button or system)
abstract final class AnalyticsScreen {
  // ── Launch ──────────────────────────────────────────────────────────────
  static const String splash = 'splash';
  static const String firstTimeLanguage = 'first_time_language';
  static const String settingsLanguage = 'settings_language';

  /// Pages are numbered, so every page has its own events and ad placement.
  static const String onboarding1 = 'onboarding_1';
  static const String onboarding2 = 'onboarding_2';
  static const String onboarding3 = 'onboarding_3';

  /// After onboarding. [unit] is the one in settings.
  static const String unitScreen = 'unit_screen';

  // ── Home & tabs ─────────────────────────────────────────────────────────
  static const String home = 'home';
  static const String tracker = 'tracker';
  static const String info = 'info';
  static const String settings = 'settings';

  // ── Tracker & Record Flows ──────────────────────────────────────────────
  static const String history = 'history';
  static const String addRecord = 'add_record';
  static const String editRecord = 'edit_record';
  static const String editTags = 'edit_tags';
  static const String editTargetRange = 'edit_target_range';

  // ── Info & Settings ─────────────────────────────────────────────────────
  static const String articleDetail = 'article_detail';
  static const String unit = 'unit';
  static const String feedback = 'feedback';
  static const String paywall = 'paywall';

  // ── Uninstall ───────────────────────────────────────────────────────────
  static const String uninstallRetention = 'uninstall_retention';
  static const String uninstallReason = 'uninstall_reason';
  static const String uninstallThankYou = 'uninstall_thank_you';
}
