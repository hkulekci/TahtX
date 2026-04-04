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

class CropRect {
  final double left;
  final double top;
  final double right;
  final double bottom;

  const CropRect({
    this.left = 0,
    this.top = 0,
    this.right = 0,
    this.bottom = 0,
  });

  bool get isActive => left > 0 || top > 0 || right > 0 || bottom > 0;

  CropRect copyWith({
    double? left,
    double? top,
    double? right,
    double? bottom,
  }) {
    return CropRect(
      left: left ?? this.left,
      top: top ?? this.top,
      right: right ?? this.right,
      bottom: bottom ?? this.bottom,
    );
  }
}

class AppSettings {
  final UiSize uiSize;
  final FilterPreset activePreset;
  final ImageFilterSettings filterSettings;
  final CropRect cropRect;

  const AppSettings({
    this.uiSize = UiSize.large,
    this.activePreset = FilterPreset.normal,
    this.filterSettings = const ImageFilterSettings(),
    this.cropRect = const CropRect(),
  });

  AppSettings copyWith({
    UiSize? uiSize,
    FilterPreset? activePreset,
    ImageFilterSettings? filterSettings,
    CropRect? cropRect,
  }) {
    return AppSettings(
      uiSize: uiSize ?? this.uiSize,
      activePreset: activePreset ?? this.activePreset,
      filterSettings: filterSettings ?? this.filterSettings,
      cropRect: cropRect ?? this.cropRect,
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
