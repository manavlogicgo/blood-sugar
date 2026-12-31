import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../utils/pref_service.dart';

/// The most important first: it keeps its time when there is no room for all.
enum NotificationType {
  paywallClose('paywall_close', 7100),
  dailyRecord('daily_record', 7200),
  inactiveUser('inactive_user', 7300),
  exportReport('export_report', 7400);

  const NotificationType(this.key, this.firstId);

  /// For events and saved values.
  final String key;

  /// Android ids are this and the ones after it.
  final int firstId;

  /// Asked for by something the user did, so it moves to another day when
  /// there is no room. The others come again by themselves.
  bool get canMove => this == paywallClose || this == exportReport;

  static NotificationType? of(Object? key) {
    for (final type in values) {
      if (type.key == key) return type;
    }
    return null;
  }
}

/// A notification with its time. Also what a tap on it gives back.
class PlannedNotification {
  const PlannedNotification({
    required this.type,
    required this.at,
    required this.title,
    required this.body,
    this.productId,
    this.fromOffer = false,
  });

  final NotificationType type;
  final DateTime at;
  final String title;
  final String body;

  /// Only [NotificationType.paywallClose]: the plan it is about, and whether
  /// the offer was closed or the paywall.
  final String? productId;
  final bool fromOffer;

  PlannedNotification movedTo(DateTime time) => PlannedNotification(
        type: type,
        at: time,
        title: title,
        body: body,
        productId: productId,
        fromOffer: fromOffer,
      );

  Map<String, Object?> toJson() => {
        'type': type.key,
        'at': at.millisecondsSinceEpoch,
        'title': title,
        'body': body,
        if (productId != null) 'product_id': productId,
        if (fromOffer) 'from_offer': true,
      };

  static PlannedNotification? parse(Object? json) {
    if (json is! Map) return null;
    final type = NotificationType.of(json['type']);
    if (type == null) return null;
    if ((json['at'], json['title'], json['body'])
        case (final int at, final String title, final String body)) {
      return PlannedNotification(
        type: type,
        at: DateTime.fromMillisecondsSinceEpoch(at),
        title: title,
        body: body,
        productId: json['product_id'] as String?,
        fromOffer: json['from_offer'] == true,
      );
    }
    return null;
  }
}

/// What has to be remembered between two starts. Never a reading.
class NotificationState {
  DateTime? lastOpen;
  bool exportUsed = false;
  int paywallCloses = 0;

  /// Waits for its time; planned again until it was shown.
  PlannedNotification? paywall;

  /// A paywall, or its offer, closed before Remote Config had the values for it.
  ({DateTime at, bool fromOffer})? closedEarly;

  /// Given to Android, by time.
  List<(NotificationType, DateTime)> scheduled = [];

  final Map<NotificationType, DateTime> lastSent = {};
  final Map<NotificationType, int> sentCount = {};

  /// Times of the last two days, for the limits.
  List<DateTime> history = [];

  /// Moves what Android has shown since the last time to the sent ones, and
  /// returns it. [allowed]: whether the user could see them.
  List<NotificationType> takeShown(DateTime now, {required bool allowed}) {
    final shown = <NotificationType>[];
    final waiting = <(NotificationType, DateTime)>[];
    for (final (type, at) in scheduled) {
      if (at.isAfter(now)) {
        waiting.add((type, at));
        continue;
      }
      if (type == NotificationType.paywallClose) paywall = null;
      if (!allowed) continue;
      shown.add(type);
      lastSent[type] = at;
      sentCount[type] = (sentCount[type] ?? 0) + 1;
      history.add(at);
    }
    scheduled = waiting;
    history = [
      for (final at in history)
        if (now.difference(at) < const Duration(days: 2)) at,
    ];
    // Its time went by while notifications were off in Remote Config.
    final pending = paywall;
    if (pending != null &&
        !pending.at.isAfter(now) &&
        !waiting.any((one) => one.$1 == NotificationType.paywallClose)) {
      paywall = null;
    }
    return shown;
  }

  Future<void> save() => PrefService.setValue(
        PrefService.notificationState,
        jsonEncode({
          'last_open': lastOpen?.millisecondsSinceEpoch,
          'export_used': exportUsed,
          'paywall_closes': paywallCloses,
          'paywall': paywall?.toJson(),
          if (closedEarly case final closed?)
            'closed_early': [
              closed.at.millisecondsSinceEpoch,
              closed.fromOffer,
            ],
          'scheduled': [
            for (final (type, at) in scheduled)
              [type.key, at.millisecondsSinceEpoch],
          ],
          'last_sent': {
            for (final MapEntry(:key, :value) in lastSent.entries)
              key.key: value.millisecondsSinceEpoch,
          },
          'sent_count': {
            for (final MapEntry(:key, :value) in sentCount.entries)
              key.key: value,
          },
          'history': [for (final at in history) at.millisecondsSinceEpoch],
        }),
      );

  static NotificationState load() {
    final raw = PrefService.getString(PrefService.notificationState);
    if (raw.isEmpty) return NotificationState();
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      DateTime time(Object? ms) =>
          DateTime.fromMillisecondsSinceEpoch(ms as int);
      final state = NotificationState()
        ..lastOpen = json['last_open'] == null ? null : time(json['last_open'])
        ..exportUsed = json['export_used'] as bool
        ..paywallCloses = json['paywall_closes'] as int
        ..paywall = PlannedNotification.parse(json['paywall'])
        ..history = [for (final at in json['history'] as List) time(at)];
      if (json['closed_early'] case [final int at, final bool fromOffer]) {
        state.closedEarly = (at: time(at), fromOffer: fromOffer);
      }
      for (final item in json['scheduled'] as List) {
        final type = NotificationType.of((item as List)[0]);
        if (type != null) state.scheduled.add((type, time(item[1])));
      }
      for (final type in NotificationType.values) {
        final sent = (json['last_sent'] as Map)[type.key];
        if (sent != null) state.lastSent[type] = time(sent);
        final count = (json['sent_count'] as Map)[type.key];
        if (count != null) state.sentCount[type] = count as int;
      }
      return state;
    } catch (e) {
      debugPrint('[LocalNotif] saved state: $e');
      return NotificationState();
    }
  }
}
