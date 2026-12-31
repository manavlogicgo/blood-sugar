import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../constant/app_strings.dart';
import 'app_toast.dart';

/// For the screens before home: the first system back only shows a toast, a
/// second one within two seconds closes the app.
class DoubleBackToExit extends StatefulWidget {
  const DoubleBackToExit({super.key, required this.child, this.enabled = true});

  /// False leaves system back alone.
  final bool enabled;
  final Widget child;

  @override
  State<DoubleBackToExit> createState() => _DoubleBackToExitState();
}

class _DoubleBackToExitState extends State<DoubleBackToExit> {
  DateTime? _lastBack;

  void _onBack() {
    final now = DateTime.now();
    final last = _lastBack;
    if (last != null && now.difference(last) < const Duration(seconds: 2)) {
      SystemNavigator.pop();
      return;
    }
    _lastBack = now;
    AppToast.show(AppStrings.pressBackAgainToExit.tr);
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !widget.enabled,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _onBack();
        },
        child: widget.child,
      );
}
