enum UiSize { small, medium, large, extraLarge }

enum FilterPreset { normal, highContrast, inverted, nightMode }

class ImageFilterSettings {
  final double contrast;
  final double brightness;
  final double sharpness;
  final double hue;
  final bool inverted;

  const ImageFilterSettings({
    this.contrast = 1.0,
    this.brightness = 1.0,
    this.sharpness = 0.0,
    this.hue = 0.0,
    this.inverted = false,
  });

  ImageFilterSettings copyWith({
    double? contrast,
    double? brightness,
    double? sharpness,
    double? hue,
    bool? inverted,
  }) {
    return ImageFilterSettings(
      contrast: contrast ?? this.contrast,
      brightness: brightness ?? this.brightness,
      sharpness: sharpness ?? this.sharpness,
      hue: hue ?? this.hue,
      inverted: inverted ?? this.inverted,
    );
  }

  static const ImageFilterSettings normal = ImageFilterSettings();

  static const ImageFilterSettings highContrast = ImageFilterSettings(
    contrast: 2.0,
    brightness: 1.1,
    sharpness: 0.5,
  );

  static const ImageFilterSettings invertedPreset = ImageFilterSettings(
    contrast: 1.5,
    brightness: 1.0,
    inverted: true,
  );

  static const ImageFilterSettings nightMode = ImageFilterSettings(
    contrast: 1.8,
    brightness: 0.7,
    inverted: true,
    hue: 30.0,
  );

  static ImageFilterSettings fromPreset(FilterPreset preset) {
    switch (preset) {
      case FilterPreset.normal:
        return normal;
      case FilterPreset.highContrast:
        return highContrast;
      case FilterPreset.inverted:
        return invertedPreset;
      case FilterPreset.nightMode:
        return nightMode;
    }
  }
}

/// 4 corner points for perspective crop (normalized 0.0 - 1.0)
class CropRegion {
  final double tlX, tlY; // top-left
  final double trX, trY; // top-right
  final double blX, blY; // bottom-left
  final double brX, brY; // bottom-right

  const CropRegion({
    this.tlX = 0, this.tlY = 0,
    this.trX = 1, this.trY = 0,
    this.blX = 0, this.blY = 1,
    this.brX = 1, this.brY = 1,
  });

  bool get isActive =>
      tlX != 0 || tlY != 0 ||
      trX != 1 || trY != 0 ||
      blX != 0 || blY != 1 ||
      brX != 1 || brY != 1;

  static const CropRegion none = CropRegion();
}

class AppSettings {
  final UiSize uiSize;
  final FilterPreset activePreset;
  final ImageFilterSettings filterSettings;
  final CropRegion cropRegion;

  const AppSettings({
    this.uiSize = UiSize.large,
    this.activePreset = FilterPreset.normal,
    this.filterSettings = const ImageFilterSettings(),
    this.cropRegion = const CropRegion(),
  });

  AppSettings copyWith({
    UiSize? uiSize,
    FilterPreset? activePreset,
    ImageFilterSettings? filterSettings,
    CropRegion? cropRegion,
  }) {
    return AppSettings(
      uiSize: uiSize ?? this.uiSize,
      activePreset: activePreset ?? this.activePreset,
      filterSettings: filterSettings ?? this.filterSettings,
      cropRegion: cropRegion ?? this.cropRegion,
    );
  }

  double get scaleFactor {
    switch (uiSize) {
      case UiSize.small:
        return 0.8;
      case UiSize.medium:
        return 1.0;
      case UiSize.large:
        return 1.3;
      case UiSize.extraLarge:
        return 1.6;
    }
  }

  double get iconSize => 24 * scaleFactor;
  double get fontSize => 14 * scaleFactor;
  double get buttonHeight => 48 * scaleFactor;
  double get buttonPadding => 12 * scaleFactor;
}
