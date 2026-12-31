import 'package:flutter/material.dart';

import 'ad_services.dart';

/// Shows the back button ad of [buttonKey] for the system back button too.
class BackAdPopScope extends StatelessWidget {
  const BackAdPopScope({
    super.key,
    required this.buttonKey,
    required this.child,
  });

  final String buttonKey;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !ADService.hasBackButtonAd(buttonKey),
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await ADService.showBackButtonAd(buttonKey);
        if (context.mounted) Navigator.of(context).pop();
      },
      child: child,
    );
  }
}
