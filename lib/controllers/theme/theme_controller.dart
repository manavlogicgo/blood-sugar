import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../utils/pref_service.dart';

/// Owns the light/dark choice: applies it to [AppColors] and saves it.
class ThemeController extends GetxController {
  final isDark = false.obs;

  @override
  void onInit() {
    super.onInit();
    isDark.value = PrefService.getBool(PrefService.isDarkTheme);
    AppColors.isDark = isDark.value;
  }

  Future<void> setDark(bool value) async {
    if (isDark.value == value) return;
    AppColors.isDark = value;
    isDark.value = value;
    _rebuildAll();
    await PrefService.setValue(PrefService.isDarkTheme, value);
    LogEventManager.logThemeChange(value ? 'dark' : 'light');
  }

  /// Widgets read [AppColors] directly, so nothing notifies them when the
  /// palette changes. Mark every element dirty, including const widgets and
  /// screens lower in the navigation stack.
  void _rebuildAll() {
    void visit(Element element) {
      element.markNeedsBuild();
      element.visitChildren(visit);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(visit);
  }
}
