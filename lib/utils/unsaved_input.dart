import 'package:flutter/material.dart';

/// For a screen where the user writes something. A tap on a notification only
/// leaves such a screen while nothing is lost by it.
mixin UnsavedInput<T extends StatefulWidget> on State<T> {
  static final _open = <UnsavedInput>{};

  /// Whether leaving now would lose something. Also while a sheet is open on
  /// top of the screen: what is chosen in it is not known here.
  static bool get isAnyOpen => _open.any(
        (screen) =>
            screen.hasUnsavedInput ||
            !(ModalRoute.of(screen.context)?.isCurrent ?? true),
      );

  bool get hasUnsavedInput;

  @override
  void initState() {
    super.initState();
    _open.add(this);
  }

  @override
  void dispose() {
    _open.remove(this);
    super.dispose();
  }
}
