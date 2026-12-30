import 'package:get/get.dart';
import '../../constant/app_constant.dart';
import '../../routes/app_routes.dart';
import '../../services/log_event_manager.dart';
import '../../utils/pref_service.dart';

class OnboardingController extends GetxController {
  final selectedUnit = AppConstant.unitMmol.obs;

  @override
  void onInit() {
    super.onInit();
    final saved = PrefService.getString(PrefService.bloodSugarUnit);
    if (saved.isNotEmpty) {
      selectedUnit.value = saved;
    }
  }

  void selectUnit(String unit) {
    selectedUnit.value = unit;
    LogEventManager.logOnboardingUnitSelect(unit);
  }

  Future<void> completeOnboarding() async {
    await PrefService.setValue(PrefService.bloodSugarUnit, selectedUnit.value);
    await PrefService.setValue(PrefService.isIntroDone, true);
    LogEventManager.logOnboardingNextClick(selectedUnit.value);
    Get.offAllNamed(AppRoutes.home);
  }
}
