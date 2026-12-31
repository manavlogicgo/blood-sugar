import 'package:get/get.dart';
import '../../localization/app_translations.dart';
import '../../routes/app_routes.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/log_event_manager.dart';
import '../../services/remote_config_service.dart';
import '../../services/shortcut_service.dart';
import '../../utils/pref_service.dart';

class LanguageController extends GetxController {
  final selectedCode = 'en'.obs;

  /// Read once, so the list cannot change while the user is choosing.
  final languages = RemoteConfigService.languages;
  bool isFirstTime = false;
  bool _leaving = false;

  String get adLabel =>
      isFirstTime ? ADLabelKey.languageScreen : ADLabelKey.settingLanguage;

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
    if (_leaving) return;
    _leaving = true;
    final code = selectedCode.value;
    await PrefService.setValue(PrefService.selectedLanguageCode, code);
    await PrefService.setValue(PrefService.isLanguageDone, true);
    await Get.updateLocale(AppTranslations.localeFor(code));
    if (!isFirstTime) ShortcutService.update();
    LogEventManager.logLanguageSave(
      languageCode: code,
      isFirstTime: isFirstTime,
    );

    await ADService.showCtaForceAd(adLabel);
    if (isFirstTime) {
      Get.offAllNamed(AppRoutes.onboarding);
    } else {
      Get.back();
    }
  }
}
