import 'package:flutter/material.dart';
import '../constant/font_sizes.dart';
import 'app_colors.dart';

class AppTextStyles {
  AppTextStyles._();

  static TextStyle get h1 => TextStyle(
    fontSize: FontSizes.h1,
    fontWeight: FontWeight.w700,
    color: AppColors.primaryText,
  );

  static TextStyle get h2 => TextStyle(
    fontSize: FontSizes.h2,
    fontWeight: FontWeight.w700,
    color: AppColors.primaryText,
  );

  static TextStyle get title => TextStyle(
    fontSize: FontSizes.title,
    fontWeight: FontWeight.w700,
    color: AppColors.primaryText,
  );

  static TextStyle get body => TextStyle(
    fontSize: FontSizes.body,
    fontWeight: FontWeight.w400,
    color: AppColors.primaryText,
  );

  static TextStyle get bodySecondary => TextStyle(
    fontSize: FontSizes.body,
    fontWeight: FontWeight.w400,
    color: AppColors.secondaryText,
  );

  static TextStyle get label => TextStyle(
    fontSize: FontSizes.label,
    fontWeight: FontWeight.w500,
    color: AppColors.secondaryText,
  );

  static TextStyle get button => TextStyle(
    fontSize: FontSizes.text16,
    fontWeight: FontWeight.w700,
    color: AppColors.onAccent,
    letterSpacing: 0.4,
  );
}
