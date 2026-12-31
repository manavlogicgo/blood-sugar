import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/ad_service/ad_services.dart';
import 'app_strings.dart';

const String appFontFamily = 'Roboto';

/// Never translated. The launcher name is in AndroidManifest.xml and Info.plist.
const String appName = 'Blood Sugar & Diabetes App';

/// [appName] on two lines, for splash.
const String splashAppName = 'Blood Sugar &\nDiabetes App';

String appVersion = '1.0.0';
String dynamicAppVersion = '1.0.0';

/// To see the consent message outside Europe: put the ID of the phone here.
/// The app prints it in Logcat ("addTestDeviceHashedId"); an emulator can use
/// any text. The message then comes on every start. Debug builds only.
const List<String> consentTestDeviceIds = [];

/// The live package, also in debug builds: only that one has a store page.
const String appPackageName = 'com.bloodsugar.diabetes.health';

Future<void> loadAppVersion() async {
  try {
    final info = await PackageInfo.fromPlatform();
    if (info.version.isNotEmpty) {
      appVersion = info.version;
      dynamicAppVersion = info.version;
    }
  } catch (_) {}
}

String _currentAppVersion() => appVersion;

// Navigation Transition
const Transition appDefaultTransition = Transition.noTransition;

/// Centralized static constants (no backend required).
class AppConstant {
  AppConstant._();

  static String get appVersion => _currentAppVersion();

  static String get playStoreWebUrl =>
      'https://play.google.com/store/apps/details?id=$appPackageName';
  static String get playStoreMarketUrl =>
      'market://details?id=$appPackageName';
  static const String manageSubscriptionsUrl =
      'https://play.google.com/store/account/subscriptions';
  static const String appStoreUrl = 'https://apps.apple.com/app/id0000000000';

  static const String privacyPolicyUrl =
      'https://blood-sugar-diabetes-app.blogspot.com/2026/12/privacy-policy.html';
  static const String termsAndConditionsUrl =
      'https://blood-sugar-diabetes-app.blogspot.com/2026/12/terms-conditions.html';

  // Blood Sugar conversion factor: 1 mmol/L = 18.0182 mg/dL
  static const double mmolToMgDlFactor = 18.0182;

  static const double minMgDl = 20.0;
  static const double maxMgDl = 600.0;
  static const double minMmol = 1.1;
  static const double maxMmol = 33.3;

  // Standard unit keys
  static const String unitMgDl = 'mg/dL';
  static const String unitMmol = 'mmol/l';
}

String get appShareLink => AppConstant.playStoreWebUrl;
const String privacyPolicyUrl = AppConstant.privacyPolicyUrl;
const String termsAndConditionsUrl = AppConstant.termsAndConditionsUrl;

String shareTextWithLink([String? message]) {
  final base = (message == null || message.trim().isEmpty)
      ? AppStrings.shareText.trParams({'app': appName})
      : message.trim();
  return base.contains(appShareLink) ? base : '$base\n$appShareLink';
}

Future<bool> openStoreListing({String? url}) async {
  ADService.suppressBackgroundOpenAdFor();
  final custom = url?.trim() ?? '';
  try {
    if (Platform.isIOS) {
      final target = custom.isNotEmpty ? custom : AppConstant.appStoreUrl;
      final uri = Uri.tryParse(target);
      if (uri == null) return false;
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
    if (custom.isNotEmpty) {
      final uri = Uri.tryParse(custom);
      if (uri == null) return false;
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
    try {
      final opened = await launchUrl(
        Uri.parse(AppConstant.playStoreMarketUrl),
        mode: LaunchMode.externalNonBrowserApplication,
      );
      if (opened) return true;
    } catch (_) {}
    return await launchUrl(
      Uri.parse(AppConstant.playStoreWebUrl),
      mode: LaunchMode.externalApplication,
    );
  } catch (e) {
    if (kDebugMode) debugPrint('[Store] open listing failed: $e');
    return false;
  }
}

Future<void> openExternalUrl(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  ADService.suppressBackgroundOpenAdFor();
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}
