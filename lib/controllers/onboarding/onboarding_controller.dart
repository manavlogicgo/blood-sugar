import 'package:get/get.dart';
import '../../constant/app_constant.dart';
import '../../data/models/paywall_flow_model.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/log_event_manager.dart';
import '../../services/marketing/paywall_flow_service.dart';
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

  bool _leaving = false;

  Future<void> completeOnboarding() async {
    if (_leaving) return;
    _leaving = true;
    await PrefService.setValue(PrefService.bloodSugarUnit, selectedUnit.value);
    await PrefService.setValue(PrefService.isIntroDone, true);
    LogEventManager.logOnboardingNextClick(1, selectedUnit.value);
    if (!await ADService.showCtaForceAd(ADLabelKey.onboarding1)) {
      await ADService.showActionAd(ADLabelKey.onboarding1NextPage);
    }
    PaywallFlowService.openHome(PaywallEntry.onboarding);
  }
}
