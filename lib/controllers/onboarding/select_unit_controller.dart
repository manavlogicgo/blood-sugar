import 'package:get/get.dart';
import '../../constant/app_constant.dart';
import '../../data/models/paywall_flow_model.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/log_event_manager.dart';
import '../../services/marketing/paywall_flow_service.dart';
import '../../utils/pref_service.dart';

/// The last step before home, after the onboarding pages.
class SelectUnitController extends GetxController {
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
    LogEventManager.logUnitScreenSelect(unit);
  }

  bool _leaving = false;

  Future<void> complete() async {
    if (_leaving) return;
    _leaving = true;
    await PrefService.setValue(PrefService.bloodSugarUnit, selectedUnit.value);
    await PrefService.setValue(PrefService.isIntroDone, true);
    LogEventManager.logUnitScreenNext(selectedUnit.value);
    if (!await ADService.showCtaForceAd(ADLabelKey.unitScreen)) {
      await ADService.showActionAd(ADLabelKey.unitScreenNextPage);
    }
    PaywallFlowService.openHome(PaywallEntry.onboarding);
  }
}
