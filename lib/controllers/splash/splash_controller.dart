import 'package:get/get.dart';
import '../../routes/app_routes.dart';
import '../../utils/pref_service.dart';

class SplashController extends GetxController {
  @override
  void onInit() {
    super.onInit();
    _navigateNext();
  }

  Future<void> _navigateNext() async {
    await Future.delayed(const Duration(milliseconds: 1400));
    final languageDone = PrefService.getBool(PrefService.isLanguageDone);
    final introDone = PrefService.getBool(PrefService.isIntroDone);

    if (!languageDone) {
      Get.offAllNamed(AppRoutes.language, arguments: {'isFirstTime': true});
    } else if (!introDone) {
      Get.offAllNamed(AppRoutes.onboarding);
    } else {
      Get.offAllNamed(AppRoutes.home);
    }
  }
}
