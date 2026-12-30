import 'package:flutter/material.dart';

/// App color palette — matches user specification exactly.
class AppColors {
  AppColors._();

  // ── Core App Surfaces ───────────────────────────────────────
  static const Color appBackground = Color(0xFF242D43);
  static const Color bottomNavBackground = Color(0xFF20273A);
  static const Color cardSurface = Color(0xFF2E3852);
  static const Color cardSurfaceElevated = Color(0xFF36415E);
  static const Color deepSurface = Color(0xFF1B2233);
  static const Color dividerColor = Color(0xFF3E4A68);

  // ── Feature / Info Card Colors ──────────────────────────────
  static const Color yellowCard = Color(0xFFFFCC00);
  static const Color tealCard = Color(0xFF29A5A6);
  static const Color redCard = Color(0xFFCE4861);
  static const Color greenCard = Color(0xFF45A971);
  static const Color blueCard = Color(0xFF528EF5);

  // ── Semantic Status Colors (Blood Sugar Ranges) ─────────────
  static const Color statusLow = blueCard;
  static const Color statusNormal = greenCard;
  static const Color statusPreDiabetes = yellowCard;
  static const Color statusDiabetes = redCard;

  // ── Accent / Primary ────────────────────────────────────────
  static const Color primary = tealCard;
  static const Color primaryLight = Color(0xFF41C1B6);
  static const Color accentMint = Color(0xFF2ED3B7);

  // ── Text Colors ─────────────────────────────────────────────
  static const Color whiteText = Color(0xFFFFFFFF);
  static const Color darkText = Color(0xFF171717);
  static const Color secondaryText = Color(0xFFAAB3C5);
  static const Color mutedText = Color(0xFF7D88A1);

  // ── Standard Helpers ────────────────────────────────────────
  static const Color whiteColor = Color(0xFFFFFFFF);
  static const Color blackColor = Color(0xFF000000);
  static const Color transparent = Colors.transparent;

  // Light-mode language screen surface (matching first-time language screen)
  static const Color languageLightBg = Color(0xFFF5F6F8);
  static const Color languageLightCard = Color(0xFFFFFFFF);
}
