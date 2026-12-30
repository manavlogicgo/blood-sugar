import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

final ValueNotifier<Color> statusBarBgColor =
    ValueNotifier<Color>(AppColors.appBackground);

class StatusBarColor extends StatefulWidget {
  const StatusBarColor({super.key, required this.color, required this.child});
  final Color color;
  final Widget child;

  @override
  State<StatusBarColor> createState() => _StatusBarColorState();
}

class _StatusBarColorState extends State<StatusBarColor> {
  Color? _previous;

  @override
  void initState() {
    super.initState();
    _previous = statusBarBgColor.value;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) statusBarBgColor.value = widget.color;
    });
  }

  @override
  void dispose() {
    final prev = _previous;
    if (prev != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        statusBarBgColor.value = prev;
      });
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
