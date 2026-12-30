import 'package:in_app_review/in_app_review.dart';
import '../constant/app_constant.dart';
import '../utils/pref_service.dart';

class RateUsService {
  RateUsService._();

  static final InAppReview _inAppReview = InAppReview.instance;

  static bool get hasRated =>
      PrefService.getBool(PrefService.rateUsHasHighRated);

  static bool shouldShowAfterSave() {
    if (hasRated) return false;
    final count = PrefService.getInt(PrefService.rateUsSaveCount);
    return count == 1;
  }

  static Future<void> incrementSaveCount() async {
    final current = PrefService.getInt(PrefService.rateUsSaveCount);
    await PrefService.setValue(PrefService.rateUsSaveCount, current + 1);
  }

  static Future<void> requestReview() async {
    await PrefService.setValue(PrefService.rateUsHasHighRated, true);
    try {
      if (await _inAppReview.isAvailable()) {
        await _inAppReview.requestReview();
      } else {
        await openStoreListing();
      }
    } catch (_) {
      await openStoreListing();
    }
  }
}
