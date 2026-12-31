import 'package:flutter/material.dart';

/// One full set of theme-dependent colors.
class _Palette {
  const _Palette({
    required this.appBackground,
    required this.bottomNavBackground,
    required this.cardSurface,
    required this.cardSurfaceElevated,
    required this.deepSurface,
    required this.dividerColor,
    required this.accent,
    required this.accentFill,
    required this.accentFillEnd,
    required this.onAccent,
    required this.onDanger,
    required this.primaryText,
    required this.secondaryText,
    required this.mutedText,
    required this.statusLow,
    required this.statusNormal,
    required this.statusPreDiabetes,
    required this.statusDiabetes,
  });

  final Color appBackground;
  final Color bottomNavBackground;
  final Color cardSurface;
  final Color cardSurfaceElevated;
  final Color deepSurface;
  final Color dividerColor;
  final Color accent;
  final Color accentFill;
  final Color accentFillEnd;
  final Color onAccent;
  final Color onDanger;
  final Color primaryText;
  final Color secondaryText;
  final Color mutedText;
  final Color statusLow;
  final Color statusNormal;
  final Color statusPreDiabetes;
  final Color statusDiabetes;
}

/// App color palette. Every color in the app comes from here.
///
/// Theme-dependent colors are getters that follow [isDark], so they cannot be
/// used inside `const` expressions. Switch themes through `ThemeController`,
/// which also rebuilds the UI.
class AppColors {
  AppColors._();

  static bool isDark = false;

  // ── Light theme: blue ───────────────────────────────────────
  static const _light = _Palette(
    appBackground: Color(0xFFF4F8FF),
    bottomNavBackground: Color(0xFFFFFFFF),
    cardSurface: Color(0xFFFFFFFF),
    cardSurfaceElevated: Color(0xFFE6EFFE),
    deepSurface: Color(0xFFDAE6FB),
    dividerColor: Color(0xFFC6D6F1),
    accent: Color(0xFF0663EC),
    accentFill: Color(0xFF0663EC),
    accentFillEnd: Color(0xFF0450C4),
    onAccent: Color(0xFFFFFFFF),
    onDanger: Color(0xFFFFFFFF),
    primaryText: Color(0xFF10141D),
    secondaryText: Color(0xFF566075),
    mutedText: Color(0xFF616B80),
    statusLow: Color(0xFF0E7490),
    statusNormal: Color(0xFF15803D),
    statusPreDiabetes: Color(0xFFB45309),
    statusDiabetes: Color(0xFFC81E1E),
  );

  // ── Dark theme: navy ────────────────────────────────────────
  static const _dark = _Palette(
    appBackground: Color(0xFF10141D),
    bottomNavBackground: Color(0xFF0C0F16),
    cardSurface: Color(0xFF1A2130),
    cardSurfaceElevated: Color(0xFF242D3F),
    deepSurface: Color(0xFF0B0E15),
    dividerColor: Color(0xFF313C52),
    accent: Color(0xFF4A90FF),
    accentFill: Color(0xFF0663EC),
    accentFillEnd: Color(0xFF0450C4),
    onAccent: Color(0xFFFFFFFF),
    onDanger: Color(0xFF10141D),
    primaryText: Color(0xFFF3F6FC),
    secondaryText: Color(0xFFA9B4C8),
    mutedText: Color(0xFF8A96AD),
    statusLow: Color(0xFF22D3EE),
    statusNormal: Color(0xFF4ADE80),
    statusPreDiabetes: Color(0xFFFBBF24),
    statusDiabetes: Color(0xFFF87171),
  );

  static _Palette get _p => isDark ? _dark : _light;

  // ── Surfaces ────────────────────────────────────────────────
  static Color get appBackground => _p.appBackground;
  static Color get bottomNavBackground => _p.bottomNavBackground;
  static Color get cardSurface => _p.cardSurface;
  static Color get cardSurfaceElevated => _p.cardSurfaceElevated;
  static Color get deepSurface => _p.deepSurface;
  static Color get dividerColor => _p.dividerColor;

  // ── Accent ──────────────────────────────────────────────────
  /// Texts, icons and borders. Lighter than the brand blue in the dark theme,
  /// where the brand blue is hard to read.
  static Color get accent => _p.accent;

  /// The brand blue, for buttons and other filled surfaces. Use [onAccent] for
  /// content on top.
  static Color get accentFill => _p.accentFill;

  /// Premium surfaces. Use [onAccent] for content on top.
  static LinearGradient get premiumGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [_p.accentFill, _p.accentFillEnd],
      );

  /// Text and icons drawn on top of [accentFill].
  static Color get onAccent => _p.onAccent;

  /// Text and icons drawn on top of [danger].
  static Color get onDanger => _p.onDanger;

  // ── Text ────────────────────────────────────────────────────
  static Color get primaryText => _p.primaryText;
  static Color get secondaryText => _p.secondaryText;
  static Color get mutedText => _p.mutedText;

  // ── Blood sugar status ──────────────────────────────────────
  static Color get statusLow => _p.statusLow;
  static Color get statusNormal => _p.statusNormal;
  static Color get statusPreDiabetes => _p.statusPreDiabetes;
  static Color get statusDiabetes => _p.statusDiabetes;

  /// Delete / remove actions.
  static Color get danger => _p.statusDiabetes;

  // ── Same in both themes ─────────────────────────────────────
  static const Color whiteColor = Color(0xFFFFFFFF);
  static const Color transparent = Colors.transparent;
  static const Color ratingStar = Color(0xFFF59E0B);

  /// Edge color of the paywall picture.
  static const Color paywallHeroBackground = Color(0xFFE4EDF9);

  // Info article cards
  static const Color articleAmber = Color(0xFFFFB84D);
  static const Color articleBrand = Color(0xFF0663EC);
  static const Color articleOrange = Color(0xFFC2410C);
  static const Color articleGreen = Color(0xFF15803D);
  static const Color articleTeal = Color(0xFF0E7490);

  /// Text on [articleAmber].
  static const Color darkText = Color(0xFF10141D);
}
