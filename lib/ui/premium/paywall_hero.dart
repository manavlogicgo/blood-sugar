import 'package:flutter/material.dart';

import '../../constant/app_assets.dart';
import '../../theme/app_colors.dart';

/// Full-width picture at the top of the paywall that fades into the screen.
class PaywallHero extends StatelessWidget {
  const PaywallHero({super.key, required this.height});
  final double height;

  @override
  Widget build(BuildContext context) {
    // The whole picture is shown; the space below it is for the fade.
    final imageHeight = height * 0.93;
    final background = AppColors.appBackground;
    return SizedBox(
      width: double.infinity,
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Ends just above the fade, or its edge shows as a thin line.
          const Positioned.fill(
            bottom: 2,
            child: ColoredBox(color: AppColors.paywallHeroBackground),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: imageHeight,
            child: Center(
              // Soft edges: the picture is narrower than the screen.
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black],
                  stops: [0, 0.05],
                ).createShader,
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: const LinearGradient(
                    colors: [
                      Colors.transparent,
                      Colors.black,
                      Colors.black,
                      Colors.transparent,
                    ],
                    stops: [0, 0.1, 0.9, 1],
                  ).createShader,
                  child: Image.asset(
                    AppAssets.paywallHero,
                    height: imageHeight,
                    cacheHeight:
                        (imageHeight * MediaQuery.devicePixelRatioOf(context))
                            .round(),
                    excludeFromSemantics: true,
                  ),
                ),
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  background.withValues(alpha: 0),
                  background.withValues(alpha: 0.7),
                  background,
                ],
                stops: const [0.7, 0.9, 0.98],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
