import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../theme/app_colors.dart';
import 'ad_format.dart';

/// Shimmer of a native ad while it loads. Every part is where the Android
/// layout of [variant] draws the real one, so nothing moves when it arrives.
class NativeAdShimmer extends StatelessWidget {
  const NativeAdShimmer({super.key, required this.variant});

  final NativeAdVariant variant;

  @override
  Widget build(BuildContext context) {
    return _Card(
      height: variant.height,
      radius: variant.radius,
      child: _Sweep(
        builder: (bone) => switch (variant) {
          NativeAdVariant.small => _small(bone),
          NativeAdVariant.medium => _medium(bone),
          NativeAdVariant.large => _large(bone),
          NativeAdVariant.mediaSquare => _mediaSquare(bone),
          NativeAdVariant.languageLargeMedia => _languageLargeMedia(bone),
          NativeAdVariant.exit => _exit(bone),
        },
      ),
    );
  }

  static Widget _small(_Bones bone) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    child: Row(
      children: [
        bone.box(width: 38, height: 38),
        const SizedBox(width: 8),
        Expanded(child: bone.texts()),
        const SizedBox(width: 8),
        bone.button(width: 85, height: 34, radius: 8),
      ],
    ),
  );

  static Widget _medium(_Bones bone) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    child: Row(
      children: [
        bone.box(width: 88, height: 88),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              bone.texts(),
              const SizedBox(height: 8),
              bone.button(height: 42),
            ],
          ),
        ),
      ],
    ),
  );

  static Widget _large(_Bones bone) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    child: Column(
      children: [
        Expanded(child: bone.box()),
        const SizedBox(height: 6),
        bone.iconAndTexts(iconSize: 40, gap: 8),
        const SizedBox(height: 8),
        bone.button(height: 52),
      ],
    ),
  );

  static Widget _mediaSquare(_Bones bone) => Padding(
    padding: const EdgeInsets.all(10),
    child: Column(
      children: [
        SizedBox(
          height: 125,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        bone.box(width: 44, height: 44),
                        const SizedBox(width: 8),
                        bone.badge(),
                      ],
                    ),
                    const SizedBox(height: 10),
                    bone.line(height: 13),
                    const SizedBox(height: 8),
                    bone.line(),
                    const SizedBox(height: 6),
                    bone.line(part: 0.6),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              bone.box(width: 145, height: 125),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(child: bone.button()),
      ],
    ),
  );

  static Widget _languageLargeMedia(_Bones bone) => Padding(
    padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
    child: Column(
      children: [
        bone.iconAndTexts(iconSize: 36, gap: 10),
        const SizedBox(height: 8),
        Expanded(child: bone.box()),
        const SizedBox(height: 8),
        bone.button(height: 48),
      ],
    ),
  );

  static Widget _exit(_Bones bone) => Padding(
    padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
    child: Column(
      children: [
        Expanded(
          child: Center(child: bone.iconAndTexts(iconSize: 48, gap: 10)),
        ),
        bone.button(height: 44),
      ],
    ),
  );
}

/// Shimmer of a banner. It has no button: a banner can look like anything.
class BannerAdShimmer extends StatelessWidget {
  const BannerAdShimmer({super.key, required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return _Card(
      height: height,
      radius: 0,
      child: _Sweep(
        builder: (bone) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Column(
            children: [
              if (height >= 180) ...[
                Expanded(child: bone.box()),
                const SizedBox(height: 8),
              ],
              bone.iconAndTexts(iconSize: 32, gap: 10),
              if (height >= 90 && height < 180) ...[
                const SizedBox(height: 8),
                Expanded(child: bone.box()),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Shimmer of the full-screen native ad, with the "Continue" button that
/// `SplashFullNativeAdScreen` puts on top.
class FullNativeAdShimmer extends StatelessWidget {
  const FullNativeAdShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.cardSurface,
      child: _Sweep(
        builder: (bone) => Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          child: Column(
            children: [
              SizedBox(
                height: 44,
                child: Row(
                  children: [
                    bone.box(width: 30, height: 20, radius: 3),
                    const Spacer(),
                    bone.box(width: 110, height: 38, radius: 12),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(child: bone.box()),
              const SizedBox(height: 14),
              Row(
                children: [
                  bone.box(width: 52, height: 52),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        bone.line(height: 15),
                        const SizedBox(height: 9),
                        bone.line(height: 12, part: 0.6),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              bone.button(height: 52),
            ],
          ),
        ),
      ),
    );
  }
}

/// The surface of an ad, the same as in NativeAdFactories.kt.
class _Card extends StatelessWidget {
  const _Card({
    required this.height,
    required this.radius,
    required this.child,
  });

  final double height;
  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColors.dividerColor),
      ),
      child: child,
    );
  }
}

/// One light that moves over all bones. A [Shimmer] has a single color, so the
/// button is painted by a second one, which moves exactly with the first.
class _Sweep extends StatelessWidget {
  const _Sweep({required this.builder});

  final Widget Function(_Bones bone) builder;

  static Widget _shimmer(Color base, double light, Widget child) =>
      Shimmer.fromColors(
        baseColor: base,
        highlightColor: Color.lerp(base, AppColors.whiteColor, light)!,
        period: const Duration(milliseconds: 1200),
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    final dark = AppColors.isDark;
    return ExcludeSemantics(
      child: Stack(
        fit: StackFit.expand,
        children: [
          _shimmer(
            dark ? AppColors.dividerColor : AppColors.deepSurface,
            dark ? 0.18 : 0.7,
            builder(const _Bones(paintsButton: false)),
          ),
          _shimmer(
            Color.lerp(AppColors.cardSurface, AppColors.accentFill, 0.55)!,
            dark ? 0.25 : 0.5,
            builder(const _Bones(paintsButton: true)),
          ),
        ],
      ),
    );
  }
}

/// The gray shapes of a shimmer: either all but the button, or only that.
class _Bones {
  const _Bones({required this.paintsButton});

  final bool paintsButton;

  Widget _bone(bool visible, double? width, double? height, double radius) =>
      Container(
        width: width ?? double.infinity,
        height: height,
        decoration: BoxDecoration(
          color: visible ? AppColors.whiteColor : AppColors.transparent,
          borderRadius: BorderRadius.circular(radius),
        ),
      );

  /// Without a size it fills its parent.
  Widget box({double? width, double? height, double radius = 10}) =>
      _bone(!paintsButton, width, height, radius);

  Widget button({double? width, double? height, double radius = 12}) =>
      _bone(paintsButton, width, height, radius);

  Widget badge() => box(width: 24, height: 16, radius: 3);

  /// A line of text over [part] of the width.
  Widget line({double height = 11, double part = 1}) => FractionallySizedBox(
    widthFactor: part,
    child: box(height: height, radius: 4),
  );

  /// "AD" and headline, with the text below.
  Widget texts() => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          badge(),
          const SizedBox(width: 6),
          Expanded(child: line(height: 13)),
        ],
      ),
      const SizedBox(height: 5),
      line(part: 0.7),
    ],
  );

  Widget iconAndTexts({required double iconSize, required double gap}) => Row(
    children: [
      box(width: iconSize, height: iconSize),
      SizedBox(width: gap),
      Expanded(child: texts()),
    ],
  );
}
