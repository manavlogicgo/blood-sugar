import 'dart:async';

import 'package:get/get.dart';
import '../../data/models/paywall_flow_model.dart';
import '../../routes/app_routes.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/app_update_service.dart';
import '../../services/connectivity_service.dart';
import '../../services/marketing/attribution_service.dart';
import '../../services/marketing/paywall_flow_service.dart';
import '../../services/notifications/local_notification_service.dart';
import '../../services/remote_config_service.dart';
import '../../services/shortcut_service.dart';
import '../../utils/pref_service.dart';
import '../premium/premium_controller.dart';

class SplashController extends GetxController {
  @override
  void onInit() {
    super.onInit();
    _navigateNext();
  }

  Future<void> _navigateNext() async {
    await ConnectivityService.waitUntilOnline();
    // The first screens depend on both answers, but a slow network must not
    // keep the user waiting.
    final setup = Future.wait([
      AttributionService.resolve(),
      RemoteConfigService.refresh(),
      // No ad for someone who already paid, also right after a reinstall.
      Get.find<PremiumController>().refreshStatus(),
    ]).timeout(const Duration(seconds: 4), onTimeout: () => const []);
    await Future.delayed(const Duration(milliseconds: 1400));
    await setup;
    AppUpdateService.logIfInstalled();
    // Nobody gets past splash with a version that must be updated.
    await AppUpdateService.runForceUpdate();
    // Consent message (only where the law needs it), then the splash ad.
    await ADService.init();
    if (await ShortcutService.takeUninstall()) {
      ShortcutService.openUninstall(replace: true);
      return;
    }
    await ADService.showSplashAd();
    // Tapped while splash was open.
    if (await ShortcutService.takeUninstall()) {
      ShortcutService.openUninstall(replace: true);
      return;
    }

    final languageDone = PrefService.getBool(PrefService.isLanguageDone);
    final introDone = PrefService.getBool(PrefService.isIntroDone);

    if (!languageDone) {
      Get.offAllNamed(AppRoutes.language, arguments: {'isFirstTime': true});
    } else if (!introDone) {
      Get.offAllNamed(AppRoutes.onboarding);
    } else if (await LocalNotificationService.openedFromPaywall()) {
      Get.offAllNamed(AppRoutes.home);
    } else {
      PaywallFlowService.openHome(PaywallEntry.reopen);
    }
  }
}
