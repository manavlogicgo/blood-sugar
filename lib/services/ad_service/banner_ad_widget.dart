import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../log_event_manager.dart';
import 'ad_helper.dart';

class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({super.key, required this.placement});
  final String placement;

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _bannerAd;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    if (!ADHelper.isPlacementEnabled(widget.placement)) return;
    _bannerAd = BannerAd(
      adUnitId: ADHelper.bannerAdID(widget.placement),
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
          LogEventManager.logAdShown(
            placement: widget.placement,
            type: 'banner',
          );
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          LogEventManager.logAdFailed(
            placement: widget.placement,
            type: 'banner',
            error: error.message,
          );
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded || _bannerAd == null) return const SizedBox.shrink();
    return SafeArea(
      top: false,
      child: SizedBox(
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
        child: AdWidget(ad: _bannerAd!),
      ),
    );
  }
}
