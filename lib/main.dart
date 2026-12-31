import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';

import 'constant/app_constant.dart';
import 'controllers/premium/premium_controller.dart';
import 'controllers/target_range/target_range_controller.dart';
import 'controllers/theme/theme_controller.dart';
import 'controllers/tracker/tracker_controller.dart';
import 'localization/app_translations.dart';
import 'routes/app_pages.dart';
import 'services/ad_service/ad_managers/revenue_threshold_manager.dart';
import 'services/analytics/screen_analytics_mixin.dart';
import 'services/connectivity_service.dart';
import 'services/device_info_service.dart';
import 'services/firebase_service.dart';
import 'services/notifications/local_notification_service.dart';
import 'services/push_notification_service.dart';
import 'services/remote_config_service.dart';
import 'services/shortcut_service.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';
import 'ui/no_internet/no_internet_gate.dart';
import 'utils/pref_service.dart';
import 'utils/status_bar_color.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  RevenueThresholdManager.startSession();
  // First, so that errors during startup are reported too.
  await FirebaseService.init();
  await FirebaseService.trace('app_init', _initApp);
  ShortcutService.init();
  ConnectivityService.start();
  SystemBackObserver.start();
  runApp(const BloodSugarApp());
  unawaited(DeviceInfoService.logOnce());
  unawaited(PushNotificationService.init());
  unawaited(LocalNotificationService.init());
}

Future<void> _initApp() async {
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  await PrefService.init();
  await PrefService.recordAppOpen();
  await loadAppVersion();
  await RemoteConfigService.init();

  // Must exist before runApp: it selects the saved palette.
  Get.put(ThemeController(), permanent: true);

  // Checks the premium status with Google Play in the background.
  Get.put(PremiumController(), permanent: true);

  // Core app-wide controllers (offline local persistence, no backend)
  Get.put(TargetRangeController(), permanent: true);
  Get.put(TrackerController(), permanent: true);
}

class BloodSugarApp extends StatelessWidget {
  const BloodSugarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return GetMaterialApp(
          title: appName,
          debugShowCheckedModeBanner: false,
          // Never changes: the real theme is applied in the builder below.
          theme: _rootTheme,
          defaultTransition: appDefaultTransition,
          transitionDuration: Duration.zero,
          translations: AppTranslations(),
          locale: _savedLocale(),
          fallbackLocale: const Locale('en'),
          supportedLocales: AppTranslations.locales,
          // Texts of Flutter itself, such as Copy and Paste.
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          initialRoute: AppPages.initial,
          getPages: AppPages.pages,
          unknownRoute: AppPages.unknown,
          navigatorObservers: [analyticsRouteObserver],
          builder: (context, child) {
            // GetMaterialApp animates changes of its own theme, which rebuilds
            // the whole app on every frame for 200 ms. Applying the theme here
            // instead makes the switch happen in a single frame.
            // Text can be up to 1.3 times as large as normal, the largest size of
            // most phones. More does not fit the cards.
            return MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: Theme(
                data: AppTheme.current,
                child: NoInternetGate(
                  child: ValueListenableBuilder<Color?>(
                    valueListenable: statusBarBgColor,
                    child: SafeArea(child: child ?? const SizedBox.shrink()),
                    builder: (context, requestedColor, safeChild) {
                      final topColor = requestedColor ?? AppColors.appBackground;
                      return AnnotatedRegion<SystemUiOverlayStyle>(
                        value: AppTheme.overlayStyleFor(topColor),
                        child: ColoredBox(
                          color: AppColors.appBackground,
                          child: Stack(
                            children: [
                              Positioned(
                                top: 0,
                                left: 0,
                                right: 0,
                                height: MediaQuery.paddingOf(context).top,
                                child: ColoredBox(color: topColor),
                              ),
                              Positioned.fill(child: safeChild!),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

final ThemeData _rootTheme = AppTheme.current;

Locale _savedLocale() {
  final code = PrefService.getString(PrefService.selectedLanguageCode);
  if (code.isNotEmpty && AppTranslations.isSupported(code)) {
    return AppTranslations.localeFor(code);
  }
  return const Locale('en');
}
