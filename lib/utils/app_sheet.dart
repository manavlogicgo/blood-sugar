import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Opens a bottom sheet over the full width of the screen. [builder] returns
/// an [AppSheet].
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) =>
    showModalBottomSheet<T>(
      context: context,
      backgroundColor: AppColors.transparent,
      isScrollControlled: true,
      // Flutter's own limit is 640, which leaves space on wide screens.
      constraints: const BoxConstraints(),
      builder: builder,
    );

/// The surface of every bottom sheet: touches the left, right and bottom edge
/// of the screen, and stays above the keyboard and the system bar.
class AppSheet extends StatelessWidget {
  const AppSheet({super.key, required this.child, this.footer, this.color});

  final Widget child;

  /// Below [child] and as wide as the sheet. Brings its own space.
  final Widget? footer;

  /// [AppColors.cardSurfaceElevated] when null.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      left: false,
      right: false,
      bottom: false,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        decoration: BoxDecoration(
          color: color ?? AppColors.cardSurfaceElevated,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    20,
                    20,
                    footer == null ? 20 : 0,
                  ),
                  child: child,
                ),
                ?footer,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
