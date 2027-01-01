import 'remote_json.dart';

/// One text of a `messages` list. Only Remote Config has them, as written.
class NotificationMessage {
  const NotificationMessage(this.title, this.body);

  final String title;
  final String body;

  static List<NotificationMessage> listOf(Object? list) => [
        if (list is List)
          for (final item in list)
            if (item is Map)
              if ((item['title'], item['body'])
                  case (final String title, final String body)
                  when title.trim().isNotEmpty && body.trim().isNotEmpty)
                NotificationMessage(title.trim(), body.trim()),
      ];
}

/// Remote Config `notif_settings`: limits for all local notifications.
class NotificationSettingsConfig {
  NotificationSettingsConfig.fromJson(Map<String, dynamic> json)
      : enabled = json.flag('enable', true),
        maxPerDay = json.whole('max_per_day', 2, max: 20),
        minGap = Duration(
          minutes: json.whole('min_gap_minutes', 120, max: 1440),
        ),
        quietStartHour = json.whole('quiet_start_hour', 22, max: 23),
        quietEndHour = json.whole('quiet_end_hour', 9, max: 23),
        randomMessage = json.flag('random_message', true);

  final bool enabled;

  /// 0 is no limit.
  final int maxPerDay;
  final Duration minGap;

  /// Nothing comes from the start until the end; the same hour is never quiet.
  final int quietStartHour;
  final int quietEndHour;

  /// False takes the messages in the order of the list.
  final bool randomMessage;

  bool isQuiet(DateTime at) => quietStartHour > quietEndHour
      ? at.hour >= quietStartHour || at.hour < quietEndHour
      : at.hour >= quietStartHour && at.hour < quietEndHour;
}

/// What every kind of notification has. Without messages it is off.
abstract class ReminderConfig {
  ReminderConfig(
    Map<String, dynamic> json, {
    bool forPremium = true,
    int hour = 0,
    int cooldown = 1440,
  })  : _enabled = json.flag('enable', true),
        showForPremium = json.flag('show_for_premium', forPremium),
        days = _days(json['days']),
        hour = json.whole('hour', hour, max: 23),
        minute = json.whole('minute', 0, max: 59),
        cooldown = Duration(
          minutes: json.whole('cooldown_minutes', cooldown, max: 86400),
        ),
        maxCount = json.whole('max_count', 0, max: 1000),
        messages = NotificationMessage.listOf(json['messages']);

  final bool _enabled;
  final bool showForPremium;

  /// As `DateTime.weekday`.
  final Set<int> days;
  final int hour;
  final int minute;

  /// Shortest time between two of this kind.
  final Duration cooldown;

  /// How often in all; 0 is no limit.
  final int maxCount;
  final List<NotificationMessage> messages;

  bool get enabled => _enabled && messages.isNotEmpty;

  static const _dayNames = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];

  /// Every day when the list is missing or has no known day.
  static Set<int> _days(Object? list) {
    final found = {
      if (list is List)
        for (final name in list.whereType<String>())
          for (final (index, day) in _dayNames.indexed)
            if (name.trim().toLowerCase().startsWith(day)) index + 1,
    };
    return found.isEmpty ? const {1, 2, 3, 4, 5, 6, 7} : found;
  }
}

/// Remote Config `notif_daily_record`.
class DailyRecordConfig extends ReminderConfig {
  DailyRecordConfig.fromJson(super.json)
      : onlyWithoutRecord = json.flag('only_if_no_record_today', true),
        super(hour: 20, cooldown: 1200);

  /// Not on a day that already has a reading.
  final bool onlyWithoutRecord;
}

/// Remote Config `notif_export_report`.
class ExportReportConfig extends ReminderConfig {
  ExportReportConfig.fromJson(super.json)
      : onlyIfNotUsed = json.flag('only_if_not_used', true),
        minRecords = json.whole('min_records', 3, max: 100000),
        afterOpen = Duration(
          seconds: switch (json['after_hours']) {
            final num hours => (hours * 3600).round().clamp(60, 720 * 3600),
            _ => 6 * 3600,
          },
        ),
        super(cooldown: 4320);

  final bool onlyIfNotUsed;

  /// Nothing to export with fewer.
  final int minRecords;

  /// How long after the app was opened. Parts of an hour are fine.
  final Duration afterOpen;
}

/// Remote Config `notif_inactive_user`.
class InactiveUserConfig extends ReminderConfig {
  InactiveUserConfig.fromJson(super.json)
      : afterDays = _afterDays(json['after_days']),
        repeatEveryDays = json.whole('repeat_every_days', 7, max: 365),
        super(hour: 10, cooldown: 720);

  /// Days since the app was opened, in ascending order.
  final List<int> afterDays;

  /// After the last of [afterDays]; 0 is never again.
  final int repeatEveryDays;

  static List<int> _afterDays(Object? list) {
    final found = {
      if (list is List)
        for (final days in list.whereType<num>())
          if (days >= 1 && days <= 365) days.toInt(),
    }.toList()
      ..sort();
    return found.isEmpty ? const [3, 7, 14] : found;
  }
}

/// Remote Config `notif_paywall_close`: the paywall, or the offer after it,
/// was closed. Premium users get it only with `show_for_premium`.
class PaywallCloseConfig extends ReminderConfig {
  PaywallCloseConfig.fromJson(super.json)
      : closeCount = json.whole('close_count', 1, min: 1, max: 50),
        delay = Duration(
          minutes: json.whole('delay_minutes', 30, min: 1, max: 43200),
        ),
        planId = json.textOrNull('plan_id'),
        offerPlanId = json.textOrNull('offer_plan_id'),
        trialMessages = NotificationMessage.listOf(json['messages_trial']),
        introMessages = NotificationMessage.listOf(json['messages_intro']),
        super(forPremium: false);

  /// Every so many closes.
  final int closeCount;
  final Duration delay;

  /// Google Play product to write about after the paywall.
  final String? planId;

  /// The same after the offer; null is the plan of the offer itself.
  final String? offerPlanId;

  /// For a plan with a free trial or a lower first price; [messages] for others.
  final List<NotificationMessage> trialMessages;
  final List<NotificationMessage> introMessages;

  @override
  bool get enabled =>
      _enabled &&
      (messages.isNotEmpty ||
          trialMessages.isNotEmpty ||
          introMessages.isNotEmpty);
}
