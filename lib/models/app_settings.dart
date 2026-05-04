enum UiSize { small, medium, large, extraLarge }

enum FilterPreset { normal, highContrast, inverted, nightMode }

/// Color overlay themes for low-vision accessibility
enum ColorTheme {
  none,           // No color filter
  grayscale,      // Grayscale
  invertGray,     // Inverted grayscale (white on black)
  yellowOnBlack,  // Yellow text on black background
  blackOnYellow,  // Black text on yellow background
  greenOnBlack,   // Green on black
  blueOnWhite,    // Blue tint on white
  sepiaLight,     // Warm sepia light
  sepiaDark,      // Warm sepia dark
  redFilter,      // Red channel only
  highContrastBW, // High contrast black/white
  binaryBW,       // Binary black on white (crisp text)
  binaryWB,       // Binary white on black (crisp text inverted)
}

class ColorThemeData {
  final String name;
  final int fgColor;   // foreground preview color (ARGB)
  final int bgColor;   // background preview color (ARGB)
  final List<double>? matrix; // 4x5 color matrix, null = no filter

  const ColorThemeData({
    required this.name,
    required this.fgColor,
    required this.bgColor,
    this.matrix,
  });

  static const themes = <ColorTheme, ColorThemeData>{
    ColorTheme.none: ColorThemeData(
      name: 'Normal',
      fgColor: 0xFF000000,
      bgColor: 0xFFFFFFFF,
    ),
    ColorTheme.grayscale: ColorThemeData(
      name: 'Gri Tonlama',
      fgColor: 0xFF333333,
      bgColor: 0xFFDDDDDD,
      matrix: [
        0.299, 0.587, 0.114, 0, 0,
        0.299, 0.587, 0.114, 0, 0,
        0.299, 0.587, 0.114, 0, 0,
        0, 0, 0, 1, 0,
      ],
    ),
    ColorTheme.invertGray: ColorThemeData(
      name: 'Ters Gri',
      fgColor: 0xFFDDDDDD,
      bgColor: 0xFF222222,
      matrix: [
        -0.299, -0.587, -0.114, 0, 255,
        -0.299, -0.587, -0.114, 0, 255,
        -0.299, -0.587, -0.114, 0, 255,
        0, 0, 0, 1, 0,
      ],
    ),
    ColorTheme.yellowOnBlack: ColorThemeData(
      name: 'Sarı-Siyah',
      fgColor: 0xFFFFFF00,
      bgColor: 0xFF1A1A2E,
      matrix: [
        -0.8, -0.587, -0.114, 0, 255,
        -0.4, -0.587, -0.114, 0, 255,
        -0.299, -0.587, -0.114, 0, 0,
        0, 0, 0, 1, 0,
      ],
    ),
    ColorTheme.blackOnYellow: ColorThemeData(
      name: 'Siyah-Sarı',
      fgColor: 0xFF000000,
      bgColor: 0xFFFFFF00,
      matrix: [
        0.5, 0.587, 0.114, 0, 40,
        0.4, 0.587, 0.114, 0, 40,
        0.1, 0.1, 0.05, 0, 0,
        0, 0, 0, 1, 0,
      ],
    ),
    ColorTheme.greenOnBlack: ColorThemeData(
      name: 'Yeşil-Siyah',
      fgColor: 0xFF00FF00,
      bgColor: 0xFF001100,
      matrix: [
        -0.299, -0.587, -0.114, 0, 0,
        -0.299, -0.587, -0.114, 0, 255,
        -0.299, -0.587, -0.114, 0, 0,
        0, 0, 0, 1, 0,
      ],
    ),
    ColorTheme.blueOnWhite: ColorThemeData(
      name: 'Mavi-Beyaz',
      fgColor: 0xFF000080,
      bgColor: 0xFFE8E8FF,
      matrix: [
        0.15, 0.15, 0.15, 0, 20,
        0.15, 0.15, 0.15, 0, 20,
        0.4, 0.5, 0.6, 0, 60,
        0, 0, 0, 1, 0,
      ],
    ),
    ColorTheme.sepiaLight: ColorThemeData(
      name: 'Sıcak Açık',
      fgColor: 0xFF5C4033,
      bgColor: 0xFFF5E6D0,
      matrix: [
        0.393, 0.769, 0.189, 0, 0,
        0.349, 0.686, 0.168, 0, 0,
        0.272, 0.534, 0.131, 0, 0,
        0, 0, 0, 1, 0,
      ],
    ),
    ColorTheme.sepiaDark: ColorThemeData(
      name: 'Sıcak Koyu',
      fgColor: 0xFFD4A574,
      bgColor: 0xFF3D2B1F,
      matrix: [
        -0.393, -0.769, -0.189, 0, 255,
        -0.349, -0.686, -0.168, 0, 200,
        -0.272, -0.534, -0.131, 0, 100,
        0, 0, 0, 1, 0,
      ],
    ),
    ColorTheme.redFilter: ColorThemeData(
      name: 'Kırmızı',
      fgColor: 0xFFFF0000,
      bgColor: 0xFF330000,
      matrix: [
        1, 0.3, 0.3, 0, 0,
        0, 0.1, 0, 0, 0,
        0, 0, 0.1, 0, 0,
        0, 0, 0, 1, 0,
      ],
    ),
    ColorTheme.highContrastBW: ColorThemeData(
      name: 'Sert Kontrast',
      fgColor: 0xFF000000,
      bgColor: 0xFFFFFFFF,
      matrix: [
        2, 2, 2, 0, -300,
        2, 2, 2, 0, -300,
        2, 2, 2, 0, -300,
        0, 0, 0, 1, 0,
      ],
    ),
    ColorTheme.binaryBW: ColorThemeData(
      name: 'Siyah Yazı',
      fgColor: 0xFF000000,
      bgColor: 0xFFFFFFFF,
      // Grayscale only, user controls contrast separately
      matrix: [
        0.33, 0.59, 0.11, 0, 30,
        0.33, 0.59, 0.11, 0, 30,
        0.33, 0.59, 0.11, 0, 30,
        0, 0, 0, 1, 0,
      ],
    ),
    ColorTheme.binaryWB: ColorThemeData(
      name: 'Beyaz Yazı',
      fgColor: 0xFFFFFFFF,
      bgColor: 0xFF000000,
      // Inverted grayscale only, user controls contrast separately
      matrix: [
        -0.33, -0.59, -0.11, 0, 225,
        -0.33, -0.59, -0.11, 0, 225,
        -0.33, -0.59, -0.11, 0, 225,
        0, 0, 0, 1, 0,
      ],
    ),
  };
}

class ImageFilterSettings {
  final double contrast;
  final double brightness;
  final double sharpness;
  final double hue;
  final bool inverted;
  final bool whiteboardMode;
  final double wbThreshold;
  final double wbSharpness;
  final double wbBrightness;

  const ImageFilterSettings({
    this.contrast = 1.0,
    this.brightness = 1.0,
    this.sharpness = 0.0,
    this.hue = 0.0,
    this.inverted = false,
    this.whiteboardMode = false,
    this.wbThreshold = 0.55,
    this.wbSharpness = 10.0,
    this.wbBrightness = 0.05,
  });

  ImageFilterSettings copyWith({
    double? contrast,
    double? brightness,
    double? sharpness,
    double? hue,
    bool? inverted,
    bool? whiteboardMode,
    double? wbThreshold,
    double? wbSharpness,
    double? wbBrightness,
  }) {
    return ImageFilterSettings(
      contrast: contrast ?? this.contrast,
      brightness: brightness ?? this.brightness,
      sharpness: sharpness ?? this.sharpness,
      hue: hue ?? this.hue,
      inverted: inverted ?? this.inverted,
      whiteboardMode: whiteboardMode ?? this.whiteboardMode,
      wbThreshold: wbThreshold ?? this.wbThreshold,
      wbSharpness: wbSharpness ?? this.wbSharpness,
      wbBrightness: wbBrightness ?? this.wbBrightness,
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

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CropRegion &&
          tlX == other.tlX && tlY == other.tlY &&
          trX == other.trX && trY == other.trY &&
          blX == other.blX && blY == other.blY &&
          brX == other.brX && brY == other.brY;

  @override
  int get hashCode => Object.hash(tlX, tlY, trX, trY, blX, blY, brX, brY);
}

class AppSettings {
  final UiSize uiSize;
  final FilterPreset activePreset;
  final ImageFilterSettings filterSettings;
  final CropRegion cropRegion;
  final ColorTheme colorTheme;

  const AppSettings({
    this.uiSize = UiSize.large,
    this.activePreset = FilterPreset.normal,
    this.filterSettings = const ImageFilterSettings(),
    this.cropRegion = const CropRegion(),
    this.colorTheme = ColorTheme.none,
  });

  AppSettings copyWith({
    UiSize? uiSize,
    FilterPreset? activePreset,
    ImageFilterSettings? filterSettings,
    CropRegion? cropRegion,
    ColorTheme? colorTheme,
  }) {
    return AppSettings(
      uiSize: uiSize ?? this.uiSize,
      activePreset: activePreset ?? this.activePreset,
      filterSettings: filterSettings ?? this.filterSettings,
      cropRegion: cropRegion ?? this.cropRegion,
      colorTheme: colorTheme ?? this.colorTheme,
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
