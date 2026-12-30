import 'package:get/get.dart';
import '../../localization/app_translations.dart';
import '../../routes/app_routes.dart';
import '../../services/log_event_manager.dart';
import '../../utils/pref_service.dart';

class LanguageController extends GetxController {
  final selectedCode = 'en'.obs;
  bool isFirstTime = false;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map && args['isFirstTime'] == true) {
      isFirstTime = true;
    }
    final saved = PrefService.getString(PrefService.selectedLanguageCode);
    selectedCode.value = saved.isNotEmpty ? saved : 'en';
  }

  void selectLanguage(String code) {
    selectedCode.value = code;
    LogEventManager.logLanguageSelect(
      languageCode: code,
      isFirstTime: isFirstTime,
    );
  }

  Future<void> confirmLanguage() async {
    final code = selectedCode.value;
    await PrefService.setValue(PrefService.selectedLanguageCode, code);
    await PrefService.setValue(PrefService.isLanguageDone, true);
    Get.updateLocale(AppTranslations.localeFor(code));
    LogEventManager.logLanguageSave(
      languageCode: code,
      isFirstTime: isFirstTime,
    );

    if (isFirstTime) {
      Get.offAllNamed(AppRoutes.onboarding);
    } else {
      Get.back();
    }
  }
}
