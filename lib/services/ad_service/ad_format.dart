/// Ad formats, with the names used in Analytics.
enum AdFormat {
  banner('banner', 'banner'),
  native('native', 'native'),
  interstitial('inter', 'interstitial'),
  appOpen('open', 'app_open');

  const AdFormat(this.eventPrefix, this.label);

  /// `inter_ad_show`, `native_ad_click`, ...
  final String eventPrefix;

  /// Value of the `ad_format` parameter.
  final String label;

  /// Reads `adsType`: banner, native_small, full_native, app_open, ...
  static AdFormat parse(String type) {
    if (type.contains('banner')) return banner;
    if (type.contains('native')) return native;
    if (type.contains('open')) return appOpen;
    return interstitial;
  }
}

/// Native designs. Every one has its own Android layout (NativeAdFactories.kt);
/// the heights match those layouts.
enum NativeAdVariant {
  small('listTileNativeAd', 60, 12),
  medium('nativeAd', 120, 16),
  large('nativeAdMain', 260, 16),
  mediaSquare('nativeAdMediaSquare', 202, 16),
  languageLargeMedia('nativeAdLanguageLargeMedia', 280, 16),
  exit('nativeAdExit', 124, 16);

  const NativeAdVariant(this.factoryId, this.height, this.radius);

  static const fullScreenFactoryId = 'splashFullNativeAd';

  final String factoryId;
  final double height;
  final double radius;

  /// Reads `layout` or `adsType`: `native_large`, `large`, `media_square`, ...
  static NativeAdVariant? tryParse(String? name) =>
      switch (name?.toLowerCase().replaceFirst('native_', '')) {
        'small' => small,
        'medium' => medium,
        'large' => large,
        'media_square' => mediaSquare,
        'large_media' || 'language_large_media' => languageLargeMedia,
        'exit' => exit,
        _ => null,
      };
}
