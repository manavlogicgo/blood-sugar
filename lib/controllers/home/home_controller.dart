import 'package:get/get.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/log_event_manager.dart';
import '../../services/notification_permission_service.dart';
import '../../services/notifications/local_notification_service.dart';
import '../../services/shortcut_service.dart';
import '../../utils/rate_us_prompt.dart';

class HomeController extends GetxController {
  final currentIndex = 0.obs;

  static const _tabNames = ['tracker', 'info', 'settings'];

  @override
  void onInit() {
    super.onInit();
    if (Get.arguments case {'tab': final int tab}) currentIndex.value = tab;
    ShortcutService.update();
    NotificationPermissionService.onHomeOpened();
    RateUsPrompt.onHomeOpened();
    LocalNotificationService.onHomeOpened();
    LogEventManager.logScreenView(_tabNames[currentIndex.value]);
  }

  /// Tap on the bottom bar, with its ad.
  void onTabTap(int index) {
    if (currentIndex.value == index) return;
    ADService.showInterstitial(
      ADLabelKey.homeBottomNavTap,
      onComplete: () => changeTab(index),
    );
  }

  void changeTab(int index) {
    if (currentIndex.value == index) return;
    currentIndex.value = index;
    LogEventManager.logHomeTabChange(
      tabIndex: index,
      tabName: _tabNames[index],
    );
    LogEventManager.logScreenView(_tabNames[index]);
  }
}
