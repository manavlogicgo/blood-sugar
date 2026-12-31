import 'remote_json.dart';

/// At which counts of something (app opens, saved records) to ask.
class RateUsRule {
  RateUsRule(this.show, Object? counts, this.repeatInterval)
      : counts = (counts is List ? counts : const [3, 6])
            .whereType<num>()
            .where((count) => count >= 1)
            .map((count) => count.toInt())
            .toList()
          ..sort();

  final bool show;

  /// In ascending order.
  final List<int> counts;

  /// After the last of [counts], again every so many; 0 is never again.
  final int repeatInterval;

  bool matches(int count) {
    if (!show || counts.isEmpty) return false;
    if (counts.contains(count)) return true;
    final past = count - counts.last;
    return past > 0 && repeatInterval > 0 && past % repeatInterval == 0;
  }
}

/// What a rating opens.
enum RateUsAction { store, feedback }

/// Remote Config `rate_us_config`, the same for every source.
class RateUsConfig {
  RateUsConfig.fromJson(Map<String, dynamic> json)
      : enabled = json.flag('enabled', true),
        session = RateUsRule(
          json.flag('session_trigger_counts_show', true),
          json['session_trigger_counts'],
          json.whole('session_repeat_interval', 3, max: 1000),
        ),
        save = RateUsRule(
          json.flag('save_trigger_counts_show', true),
          json['save_trigger_counts'],
          json.whole('save_repeat_interval', 3, max: 1000),
        ),
        homeDelay = Duration(
          milliseconds: json.whole('show_on_home_delay_ms', 3000, max: 60000),
        ),
        saveDelay = Duration(
          milliseconds: json.whole('show_on_result_delay_ms', 2000, max: 60000),
        ),
        highRatingThreshold =
            json.whole('high_rating_threshold', 4, min: 1, max: 5),
        highRatingAction =
            _action(json.textOrNull('high_rating_action'), RateUsAction.store),
        lowRatingAction = _action(
          json.textOrNull('low_rating_action'),
          RateUsAction.feedback,
        ),
        repeatAfterHighRating = json.flag('repeat_after_high_rating', false),
        repeatAfterLowRating = json.flag('repeat_after_low_rating', true);

  static RateUsAction _action(String? name, RateUsAction fallback) =>
      RateUsAction.values.asNameMap()[name?.toLowerCase()] ?? fallback;

  /// False: the sheet only opens from Settings.
  final bool enabled;

  /// Counts app opens.
  final RateUsRule session;

  /// Counts new records.
  final RateUsRule save;

  /// How long after home opened, or a record was saved, the sheet comes.
  final Duration homeDelay;
  final Duration saveDelay;

  /// Stars from which a rating is a high one.
  final int highRatingThreshold;
  final RateUsAction highRatingAction;
  final RateUsAction lowRatingAction;

  /// Whether to ask again after such a rating.
  final bool repeatAfterHighRating;
  final bool repeatAfterLowRating;
}
