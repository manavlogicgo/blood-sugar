import 'package:get/get.dart';

import '../../controllers/premium/premium_controller.dart';
import '../../data/models/paywall_flow_model.dart';
import '../../routes/app_routes.dart';
import '../remote_config_service.dart';

/// Decides if the paywall comes before the home screen.
class PaywallFlowService {
  PaywallFlowService._();

  /// Opens home, or the paywall first when the flow of [entry] says so.
  static void openHome(PaywallEntry entry) {
    final showPaywall =
        RemoteConfigService.paywallFlow[entry].enabled &&
        Get.find<PremiumController>().isLocked;
    if (showPaywall) {
      Get.offAllNamed(AppRoutes.paywall, arguments: entry);
    } else {
      Get.offAllNamed(AppRoutes.home);
    }
  }
}
