import 'package:get/get.dart';
import '../../services/log_event_manager.dart';

class HomeController extends GetxController {
  final currentIndex = 0.obs;

  static const _tabNames = ['tracker', 'info', 'settings'];

  void changeTab(int index) {
    if (currentIndex.value == index) return;
    currentIndex.value = index;
    LogEventManager.logHomeTabChange(
      tabIndex: index,
      tabName: _tabNames[index],
    );
  }
}
