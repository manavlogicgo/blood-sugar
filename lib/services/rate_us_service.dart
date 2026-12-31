import '../data/models/rate_us_config_model.dart';
import '../utils/pref_service.dart';
import 'remote_config_service.dart';

/// Decides by Remote Config `rate_us_config` when to ask for a rating and what
/// a rating opens. `RateUsPrompt` shows the sheet.
class RateUsService {
  RateUsService._();

  static RateUsConfig get config => RemoteConfigService.rateUs;

  static bool isHighRating(int stars) => stars >= config.highRatingThreshold;

  static RateUsAction actionFor(int stars) => isHighRating(stars)
      ? config.highRatingAction
      : config.lowRatingAction;

  /// Not after a rating that ends it.
  static bool get canAsk {
    if (!config.enabled) return false;
    if (PrefService.getBool(PrefService.rateUsHasHighRated)) {
      return config.repeatAfterHighRating;
    }
    if (PrefService.getBool(PrefService.rateUsHasLowRated)) {
      return config.repeatAfterLowRating;
    }
    return true;
  }

  static bool get isSessionDue =>
      canAsk &&
      config.session.matches(PrefService.getInt(PrefService.appOpenCount));

  /// Counts a new record and returns whether it is time to ask. It counts also
  /// while asking is off, so the number is right when it is turned on.
  static Future<bool> countSave() async {
    final count = PrefService.getInt(PrefService.rateUsSaveCount) + 1;
    await PrefService.setValue(PrefService.rateUsSaveCount, count);
    return canAsk && config.save.matches(count);
  }

  static Future<void> saveRating(int stars) => PrefService.setValue(
        isHighRating(stars)
            ? PrefService.rateUsHasHighRated
            : PrefService.rateUsHasLowRated,
        true,
      );
}
