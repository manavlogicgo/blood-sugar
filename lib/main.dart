import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'constant/app_constant.dart';
import 'controllers/target_range/target_range_controller.dart';
import 'controllers/tracker/tracker_controller.dart';
import 'localization/app_translations.dart';
import 'routes/app_pages.dart';
import 'services/ad_service/ad_services.dart';
import 'services/analytics/screen_analytics_mixin.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';
import 'utils/pref_service.dart';
import 'utils/status_bar_color.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  await PrefService.init();
  await PrefService.recordAppOpen();
  await loadAppVersion();
  await ADService.init();

  // Core app-wide controllers (offline local persistence, no backend)
  Get.put(TargetRangeController(), permanent: true);
  Get.put(TrackerController(), permanent: true);

  runApp(const BloodSugarApp());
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
          theme: AppTheme.darkTheme,
          themeMode: ThemeMode.dark,
          defaultTransition: appDefaultTransition,
          transitionDuration: Duration.zero,
          translations: AppTranslations(),
          locale: _savedLocale(),
          fallbackLocale: const Locale('en'),
          initialRoute: AppPages.initial,
          getPages: AppPages.pages,
          unknownRoute: AppPages.unknown,
          navigatorObservers: [analyticsRouteObserver],
          builder: (context, child) {
            return ValueListenableBuilder<Color>(
              valueListenable: statusBarBgColor,
              child: SafeArea(
                child: child ?? const SizedBox.shrink(),
              ),
              builder: (context, topColor, safeChild) {
                return AnnotatedRegion<SystemUiOverlayStyle>(
                  value: const SystemUiOverlayStyle(
                    statusBarColor: AppColors.appBackground,
                    statusBarIconBrightness: Brightness.light,
                    statusBarBrightness: Brightness.dark,
                    systemNavigationBarColor: AppColors.bottomNavBackground,
                    systemNavigationBarIconBrightness: Brightness.light,
                  ).copyWith(statusBarColor: topColor),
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
            );
          },
        );
      },
    );
  }
}

Locale _savedLocale() {
  final code = PrefService.getString(PrefService.selectedLanguageCode);
  if (code.isNotEmpty && AppTranslations.isSupported(code)) {
    return AppTranslations.localeFor(code);
  }
  return const Locale('en');
}
