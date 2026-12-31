import '../../../utils/pref_service.dart';
import '../../remote_config_service.dart';
import '../ad_format.dart';

/// Taichi model: adds up what a user's ads earn in a day. Each time the sum
/// reaches `repeatable_lifetime_revenue_values` it gives the event
/// `Total_Ads_Revenue_<amount>` and starts again from zero. Google Ads
/// campaigns can use the event as a conversion.
class RevenueThresholdManager {
  RevenueThresholdManager._();

  static DateTime _sessionStart = DateTime.now();

  /// Call when the app starts, for `session_duration`.
  static void startSession() => _sessionStart = DateTime.now();

  static int _count(AdFormat format) =>
      PrefService.getInt('${PrefService.paidAdCount}${format.name}');

  /// 0.01 -> 0_01, 1.0 -> 1
  static String _name(double amount) =>
      '$amount'.replaceFirst(RegExp(r'\.0$'), '').replaceAll('.', '_');

  /// Adds the [revenue] of one ad. Returns the event to log, or null while the
  /// amount is not reached. The money is in `value`, the rest is for reports.
  static ({String event, double value, Map<String, dynamic> params})? add(
    double revenue,
    AdFormat format,
  ) {
    final now = DateTime.now();
    final lifetime =
        PrefService.getDouble(PrefService.adRevenueLifetime) + revenue;
    PrefService.setValue(PrefService.adRevenueLifetime, lifetime);
    PrefService.setValue(
      '${PrefService.paidAdCount}${format.name}',
      _count(format) + 1,
    );

    final today = now.toIso8601String().substring(0, 10);
    final before = PrefService.getString(PrefService.adRevenueDate) == today
        ? PrefService.getDouble(PrefService.adRevenueToday)
        : 0.0;
    final sum = before + revenue;
    final milestone = RemoteConfigService.revenueMilestone;
    // The small part is for sums such as 0.1 + 0.2.
    final reached = sum + 1e-9 >= milestone;
    PrefService.setValue(PrefService.adRevenueDate, today);
    PrefService.setValue(PrefService.adRevenueToday, reached ? 0.0 : sum);
    if (!reached) return null;
    return (
      event: 'Total_Ads_Revenue_${_name(milestone)}',
      value: sum,
      params: {
        'total_session_ad_value': sum,
        'ad_impression_count': AdFormat.values.map(_count).reduce(
              (a, b) => a + b,
            ),
        'rewarded_count': 0, // The app has no rewarded ads.
        'interstitial_count': _count(AdFormat.interstitial),
        'app_open_count': _count(AdFormat.appOpen),
        // Everything inside a screen, as in our other apps.
        'banner_count': _count(AdFormat.banner) + _count(AdFormat.native),
        'session_duration': now.difference(_sessionStart).inSeconds,
        'triggered_milestone': milestone,
        'total_lifetime_revenue': lifetime,
        'revenue_updated_time': now.millisecondsSinceEpoch,
      },
    );
  }
}
