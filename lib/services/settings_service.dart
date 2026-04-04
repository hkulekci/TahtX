import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/camera_settings.dart';
import '../models/app_settings.dart';

class SettingsService {
  static const _cameraKey = 'camera_settings';
  static const _uiSizeKey = 'ui_size';
  static const _presetKey = 'filter_preset';
  static const _contrastKey = 'filter_contrast';
  static const _brightnessKey = 'filter_brightness';
  static const _sharpnessKey = 'filter_sharpness';
  static const _hueKey = 'filter_hue';
  static const _invertedKey = 'filter_inverted';
  static const _textEnhanceKey = 'filter_text_enhance';
  static const _cropKey = 'crop_region';
  static const _colorThemeKey = 'color_theme';

  late final SharedPreferences _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  Future<void> saveCameraSettings(CameraSettings settings) async {
    await _prefs.setString(_cameraKey, jsonEncode(settings.toJson()));
  }

  CameraSettings loadCameraSettings() {
    final json = _prefs.getString(_cameraKey);
    if (json == null) return const CameraSettings();
    return CameraSettings.fromJson(jsonDecode(json) as Map<String, dynamic>);
  }

  Future<void> saveAppSettings(AppSettings settings) async {
    await _prefs.setInt(_uiSizeKey, settings.uiSize.index);
    await _prefs.setInt(_presetKey, settings.activePreset.index);
    await _prefs.setDouble(_contrastKey, settings.filterSettings.contrast);
    await _prefs.setDouble(_brightnessKey, settings.filterSettings.brightness);
    await _prefs.setDouble(_sharpnessKey, settings.filterSettings.sharpness);
    await _prefs.setDouble(_hueKey, settings.filterSettings.hue);
    await _prefs.setBool(_invertedKey, settings.filterSettings.inverted);
    await _prefs.setDouble(_textEnhanceKey, settings.filterSettings.textEnhance);
    final c = settings.cropRegion;
    await _prefs.setInt(_colorThemeKey, settings.colorTheme.index);
    await _prefs.setString(_cropKey, jsonEncode([
      c.tlX, c.tlY, c.trX, c.trY,
      c.blX, c.blY, c.brX, c.brY,
    ]));
  }

  AppSettings loadAppSettings() {
    return AppSettings(
      uiSize: UiSize.values[_prefs.getInt(_uiSizeKey) ?? UiSize.large.index],
      activePreset: FilterPreset
          .values[_prefs.getInt(_presetKey) ?? FilterPreset.normal.index],
      filterSettings: ImageFilterSettings(
        contrast: _prefs.getDouble(_contrastKey) ?? 1.0,
        brightness: _prefs.getDouble(_brightnessKey) ?? 1.0,
        sharpness: _prefs.getDouble(_sharpnessKey) ?? 0.0,
        hue: _prefs.getDouble(_hueKey) ?? 0.0,
        inverted: _prefs.getBool(_invertedKey) ?? false,
        textEnhance: _prefs.getDouble(_textEnhanceKey) ?? 0.0,
      ),
      cropRegion: _loadCropRegion(),
      colorTheme: ColorTheme.values[
          _prefs.getInt(_colorThemeKey) ?? ColorTheme.none.index],
    );
  }

  CropRegion _loadCropRegion() {
    final json = _prefs.getString(_cropKey);
    if (json == null) return const CropRegion();
    final list = (jsonDecode(json) as List).cast<num>();
    if (list.length != 8) return const CropRegion();
    return CropRegion(
      tlX: list[0].toDouble(), tlY: list[1].toDouble(),
      trX: list[2].toDouble(), trY: list[3].toDouble(),
      blX: list[4].toDouble(), blY: list[5].toDouble(),
      brX: list[6].toDouble(), brY: list[7].toDouble(),
    );
  }
}
