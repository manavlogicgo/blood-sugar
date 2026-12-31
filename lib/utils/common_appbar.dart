import 'package:flutter/material.dart';
import '../constant/font_sizes.dart';
import '../services/ad_service/back_ad_pop_scope.dart';
import '../theme/app_colors.dart';

class CommonAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CommonAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.onBack,
    this.backgroundColor,
    this.titleColor,
    this.iconColor,
    this.actions,
    this.showBack = true,
    this.backAdKey,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final Color? backgroundColor;
  final Color? titleColor;
  final Color? iconColor;
  final List<Widget>? actions;
  final bool showBack;

  /// `<screen>_back`, for the system back button of screens with a back ad.
  final String? backAdKey;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 4);

  @override
  Widget build(BuildContext context) {
    final key = backAdKey;
    final bar = _buildBar(context);
    return key == null ? bar : BackAdPopScope(buttonKey: key, child: bar);
  }

  Widget _buildBar(BuildContext context) {
    return AppBar(
      backgroundColor: backgroundColor ?? AppColors.appBackground,
      elevation: 0,
      centerTitle: false,
      leading: showBack
          ? IconButton(
              icon: Icon(
                Icons.arrow_back_rounded,
                color: iconColor ?? AppColors.primaryText,
              ),
              onPressed: onBack ?? () => Navigator.of(context).maybePop(),
            )
          : null,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: TextStyle(
              color: titleColor ?? AppColors.primaryText,
              fontSize: FontSizes.text19,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (subtitle != null)
            Text(
              subtitle!,
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: FontSizes.text12,
                fontWeight: FontWeight.w400,
              ),
            ),
        ],
      ),
      actions: actions,
    );
  }
}
