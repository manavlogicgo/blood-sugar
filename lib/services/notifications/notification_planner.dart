import 'dart:math';

import '../../data/models/notification_config_model.dart';
import '../../data/models/premium_plan_model.dart';
import '../../ui/premium/paywall_texts.dart';
import '../remote_config_service.dart';
import 'notification_state.dart';

/// Decides by Remote Config which notifications come when. Changes nothing.
class NotificationPlanner {
  NotificationPlanner({
    required this.now,
    required this.state,
    required this.isPremium,
    required this.recordCount,
    required this.hasRecordToday,
  });

  final DateTime now;
  final NotificationState state;
  final bool isPremium;
  final int recordCount;
  final bool hasRecordToday;

  /// Daily ones are planned this far ahead, and again at every app open.
  static const dailyDays = 14;
  static const _maxInactive = 10;

  late final NotificationSettingsConfig _settings =
      RemoteConfigService.notifSettings;

  /// Android needs a time in the future.
  late final DateTime _soon = now.add(const Duration(minutes: 1));

  /// Everything from now on, in order of time.
  List<PlannedNotification> plan() {
    if (!_settings.enabled) return const [];
    // In the order of NotificationType: the first ones get their time.
    final wanted = [..._paywall(), ..._daily(), ..._inactive(), ..._export()];
    final taken = [...state.history];
    final planned = <PlannedNotification>[];
    for (final one in wanted) {
      final at = _freeTime(one, taken);
      if (at == null) continue;
      taken.add(at);
      planned.add(one.movedTo(at));
    }
    return planned..sort((a, b) => a.at.compareTo(b.at));
  }

  bool _isOn(ReminderConfig config) =>
      config.enabled && (config.showForPremium || !isPremium);

  bool _hasLeft(NotificationType type, ReminderConfig config) =>
      config.maxCount == 0 || (state.sentCount[type] ?? 0) < config.maxCount;

  /// Whether another one after the paywall is allowed at [at].
  bool canSendPaywall(PaywallCloseConfig config, DateTime at) {
    const type = NotificationType.paywallClose;
    final last = state.lastSent[type];
    return _settings.enabled &&
        _isOn(config) &&
        _hasLeft(type, config) &&
        (last == null || at.difference(last) >= config.cooldown);
  }

  List<PlannedNotification> _paywall() {
    final pending = state.paywall;
    if (pending == null || !_isOn(RemoteConfigService.notifPaywallClose)) {
      return const [];
    }
    // Later than its time when that was in the quiet hours.
    return [pending.at.isAfter(_soon) ? pending : pending.movedTo(_soon)];
  }

  List<PlannedNotification> _daily() {
    final config = RemoteConfigService.notifDailyRecord;
    if (!_isOn(config)) return const [];
    return _series(NotificationType.dailyRecord, config, [
      for (var day = 0; day < dailyDays; day++)
        if (day > 0 || !config.onlyWithoutRecord || !hasRecordToday)
          if (_dayAt(now, day, config) case final at
              when config.days.contains(at.weekday))
            at,
    ]);
  }

  List<PlannedNotification> _inactive() {
    final config = RemoteConfigService.notifInactiveUser;
    if (!_isOn(config)) return const [];
    final after = [...config.afterDays];
    while (config.repeatEveryDays > 0 && after.length < _maxInactive) {
      after.add(after.last + config.repeatEveryDays);
    }
    return _series(NotificationType.inactiveUser, config, [
      for (final days in after.take(_maxInactive))
        _allowedDay(_dayAt(state.lastOpen ?? now, days, config), config.days),
    ]);
  }

  List<PlannedNotification> _export() {
    const type = NotificationType.exportReport;
    final config = RemoteConfigService.notifExportReport;
    if (!_isOn(config) ||
        !_hasLeft(type, config) ||
        recordCount < max(1, config.minRecords) ||
        (config.onlyIfNotUsed && state.exportUsed)) {
      return const [];
    }
    var at = (state.lastOpen ?? now).add(config.afterOpen);
    final earliest = state.lastSent[type]?.add(config.cooldown);
    if (earliest != null && at.isBefore(earliest)) at = earliest;
    return _series(type, config, [_allowedDay(at, config.days)]);
  }

  /// One for each of [times] that is not over and not too soon after another.
  List<PlannedNotification> _series(
    NotificationType type,
    ReminderConfig config,
    List<DateTime> times,
  ) {
    final sent = state.sentCount[type] ?? 0;
    var last = state.lastSent[type];
    int? lastMessage;
    final result = <PlannedNotification>[];
    for (final at in times) {
      if (!at.isAfter(_soon)) continue;
      if (last != null && at.difference(last) < config.cooldown) continue;
      if (config.maxCount > 0 && sent + result.length >= config.maxCount) break;
      final index = _pick(
        config.messages.length,
        at,
        sent + result.length,
        notThis: lastMessage,
      );
      final message = config.messages[index];
      result.add(
        PlannedNotification(
          type: type,
          at: at,
          title: message.title,
          body: message.body,
        ),
      );
      last = at;
      lastMessage = index;
    }
    return result;
  }

  /// The same time always gets the same text, so planning again changes none.
  int _pick(int count, DateTime at, int turn, {int? notThis}) {
    if (!_settings.randomMessage) return turn % count;
    final index = Random(at.millisecondsSinceEpoch ~/ 60000).nextInt(count);
    return index == notThis ? (index + 1) % count : index;
  }

  /// What to say about [plan]. Null when nothing fits it, such as a lifetime
  /// plan and texts with a {period}: a wrong or half price is never shown.
  NotificationMessage? paywallMessage(
    PaywallCloseConfig config,
    PremiumPlanModel plan,
    DateTime at,
  ) {
    final values = planValues(plan);
    bool fits(NotificationMessage message) => RegExp(r'\{(\w+)\}')
        .allMatches('${message.title} ${message.body}')
        .every((match) => (values[match[1]] ?? '').isNotEmpty);
    final special = plan.trialDays > 0
        ? config.trialMessages
        : plan.intro != null
            ? config.introMessages
            : const <NotificationMessage>[];
    for (final list in [special, config.messages]) {
      final usable = list.where(fits).toList();
      if (usable.isEmpty) continue;
      final message = usable[_pick(
        usable.length,
        at,
        state.sentCount[NotificationType.paywallClose] ?? 0,
      )];
      return NotificationMessage(
        remoteText(message.title, values),
        remoteText(message.body, values),
      );
    }
    return null;
  }

  static DateTime _dayAt(DateTime from, int days, ReminderConfig config) =>
      DateTime(
        from.year,
        from.month,
        from.day + days,
        config.hour,
        config.minute,
      );

  static DateTime _allowedDay(DateTime at, Set<int> days) {
    var day = at;
    while (!days.contains(day.weekday)) {
      day = DateTime(day.year, day.month, day.day + 1, day.hour, day.minute);
    }
    return day;
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  DateTime _afterQuiet(DateTime at) {
    if (!_settings.isQuiet(at)) return at;
    final end = DateTime(at.year, at.month, at.day, _settings.quietEndHour);
    return end.isAfter(at)
        ? end
        : DateTime(at.year, at.month, at.day + 1, _settings.quietEndHour);
  }

  /// The first time from its own on that keeps all limits. Null when it has
  /// none that day and may not move to another.
  DateTime? _freeTime(PlannedNotification one, List<DateTime> taken) {
    var at = _afterQuiet(one.at);
    final day = at;
    for (var tries = 0; tries < 50; tries++) {
      final isFull = _settings.maxPerDay > 0 &&
          taken.where((other) => _sameDay(other, at)).length >=
              _settings.maxPerDay;
      final close = taken.where(
        (other) => other.difference(at).abs() < _settings.minGap,
      );
      if (!isFull && close.isEmpty) return at;
      at = isFull
          ? DateTime(at.year, at.month, at.day + 1, _settings.quietEndHour)
          : close.reduce((a, b) => a.isAfter(b) ? a : b).add(_settings.minGap);
      at = _afterQuiet(at);
      if (one.type == NotificationType.exportReport) {
        at = _allowedDay(at, RemoteConfigService.notifExportReport.days);
      }
      if (!one.type.canMove && !_sameDay(at, day)) return null;
    }
    return null;
  }
}
