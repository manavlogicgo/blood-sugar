import '../../../utils/pref_service.dart';
import '../../remote_config_service.dart';

/// Taichi model: adds up what a user's ads earn in a day. Each time the sum
/// reaches `repeatable_lifetime_revenue_values` it gives the event
/// `Total_Ads_Revenue_<amount>` and starts again from zero. Google Ads
/// campaigns can use the event as a conversion.
class RevenueThresholdManager {
  RevenueThresholdManager._();

  /// 0.01 -> 0_01, 1.0 -> 1
  static String _name(double amount) =>
      '$amount'.replaceFirst(RegExp(r'\.0$'), '').replaceAll('.', '_');

  /// Adds the [revenue] of one ad. Returns the event to log with its value, or
  /// null while the amount is not reached.
  static ({String event, double value})? add(double revenue) {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final before = PrefService.getString(PrefService.adRevenueDate) == today
        ? PrefService.getDouble(PrefService.adRevenueToday)
        : 0.0;
    final sum = before + revenue;
    final milestone = RemoteConfigService.revenueMilestone;
    // The small part is for sums such as 0.1 + 0.2.
    final reached = sum + 1e-9 >= milestone;
    PrefService.setValue(PrefService.adRevenueDate, today);
    PrefService.setValue(PrefService.adRevenueToday, reached ? 0.0 : sum);
    return reached
        ? (event: 'Total_Ads_Revenue_${_name(milestone)}', value: sum)
        : null;
  }
}
