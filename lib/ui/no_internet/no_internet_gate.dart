import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_assets.dart';
import '../../constant/app_strings.dart';
import '../../constant/font_sizes.dart';
import '../../services/connectivity_service.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../utils/app_toast.dart';
import '../../utils/common_button.dart';

/// Covers [child], the whole app with its dialogs, while there is no internet.
/// Nothing below is closed, so the user goes on exactly where they were.
class NoInternetGate extends StatefulWidget {
  const NoInternetGate({super.key, required this.child});
  final Widget child;

  @override
  State<NoInternetGate> createState() => _NoInternetGateState();
}

class _NoInternetGateState extends State<NoInternetGate> {
  late final Worker _worker = ever(ConnectivityService.isOnline, (online) {
    // The keyboard would stay on top.
    if (!online) FocusManager.instance.primaryFocus?.unfocus();
  });

  @override
  void initState() {
    super.initState();
    _worker;
  }

  @override
  void dispose() {
    _worker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final online = ConnectivityService.isOnline.value;
      return Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(excluding: !online, child: widget.child),
          if (!online) const _NoInternetScreen(),
        ],
      );
    });
  }
}

class _NoInternetScreen extends StatefulWidget {
  const _NoInternetScreen();

  @override
  State<_NoInternetScreen> createState() => _NoInternetScreenState();
}

class _NoInternetScreenState extends State<_NoInternetScreen> {
  bool _checking = false;

  Future<void> _tryAgain() async {
    LogEventManager.logClick('no_internet', 'try_again');
    setState(() => _checking = true);
    final online = await ConnectivityService.refresh();
    // With internet this screen is already gone.
    if (!mounted) return;
    setState(() => _checking = false);
    if (!online) AppToast.show(AppStrings.stillNoInternet.tr);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.appBackground,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _Picture(
                            size: math.min(
                              math.min(constraints.maxWidth, 320),
                              math.max(constraints.maxHeight * 0.55, 150),
                            ),
                          ),
                          const SizedBox(height: 28),
                          Text(
                            AppStrings.noInternetTitle.tr,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.primaryText,
                              fontSize: FontSizes.text24,
                              fontWeight: FontWeight.w700,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            AppStrings.noInternetMsg.tr,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: FontSizes.text14,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              CommonButton(
                text: _checking ? AppStrings.pleaseWait.tr : AppStrings.retry.tr,
                enabled: !_checking,
                onTap: _tryAgain,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Picture extends StatelessWidget {
  const _Picture({required this.size});
  final double size;

  /// The drawing has a wide empty edge, which is left out.
  static const _zoom = 1.22;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: AppColors.dividerColor.withValues(
            alpha: AppColors.isDark ? 0.3 : 0.7,
          ),
        ),
      ),
      child: Transform.scale(
        scale: _zoom,
        child: Image.asset(
          AppAssets.noInternet,
          fit: BoxFit.cover,
          // The file is much larger than it is shown.
          cacheWidth:
              (size * _zoom * MediaQuery.devicePixelRatioOf(context)).round(),
        ),
      ),
    );
  }
}
