import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  /// Theme matching the palette currently active in [AppColors].
  static ThemeData get current {
    // Text on [AppColors.accent], which is a light blue in the dark theme.
    final onPrimary =
        AppColors.isDark ? AppColors.appBackground : AppColors.onAccent;
    final brightness = AppColors.isDark ? Brightness.dark : Brightness.light;
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: AppColors.appBackground,
      primaryColor: AppColors.accent,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.accent,
        brightness: brightness,
        primary: AppColors.accent,
        onPrimary: onPrimary,
        secondary: AppColors.accent,
        onSecondary: onPrimary,
        surface: AppColors.cardSurface,
        onSurface: AppColors.primaryText,
        error: AppColors.danger,
        onError: AppColors.onDanger,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.appBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: AppColors.primaryText),
        titleTextStyle: TextStyle(
          color: AppColors.primaryText,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        systemOverlayStyle: overlayStyleFor(AppColors.appBackground),
      ),
      dividerColor: AppColors.dividerColor,
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: AppColors.accent,
        selectionColor: AppColors.accent.withValues(alpha: 0.4),
        selectionHandleColor: AppColors.accent,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.bottomNavBackground,
        selectedItemColor: AppColors.accent,
        unselectedItemColor: AppColors.secondaryText,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      cardColor: AppColors.cardSurface,
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.cardSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    );
  }

  /// Standard card. White cards need an edge to stand out from the light
  /// background, so use this instead of a plain [AppColors.cardSurface] box.
  static BoxDecoration card([double radius = 16]) => BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColors.dividerColor),
        boxShadow: [
          if (!AppColors.isDark)
            BoxShadow(
              color: AppColors.primaryText.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
        ],
      );

  /// System bar style whose status bar icons stay readable on [topColor].
  static SystemUiOverlayStyle overlayStyleFor(Color topColor) {
    final topIsDark =
        ThemeData.estimateBrightnessForColor(topColor) == Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: topColor,
      statusBarIconBrightness: topIsDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: topIsDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: AppColors.bottomNavBackground,
      systemNavigationBarIconBrightness:
          AppColors.isDark ? Brightness.light : Brightness.dark,
    );
  }
}
