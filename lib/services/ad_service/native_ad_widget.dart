import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'ad_helper.dart';
import 'ad_managers/ad_manager_native.dart';

class NativeAdWidget extends StatefulWidget {
  const NativeAdWidget({super.key, required this.placement, this.height = 96});
  final String placement;
  final double height;

  @override
  State<NativeAdWidget> createState() => _NativeAdWidgetState();
}

class _NativeAdWidgetState extends State<NativeAdWidget> {
  NativeAd? _nativeAd;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    if (!ADHelper.isPlacementEnabled(widget.placement)) return;
    _nativeAd = AdManagerNative.load(
      placement: widget.placement,
      onLoaded: (_) {
        if (mounted) setState(() => _loaded = true);
      },
      onFailed: (_) {},
    );
  }

  @override
  void dispose() {
    _nativeAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded || _nativeAd == null) return const SizedBox.shrink();
    return SizedBox(height: widget.height, child: AdWidget(ad: _nativeAd!));
  }
}
