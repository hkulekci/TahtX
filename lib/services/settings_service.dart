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
  static const _cropLeftKey = 'crop_left';
  static const _cropTopKey = 'crop_top';
  static const _cropRightKey = 'crop_right';
  static const _cropBottomKey = 'crop_bottom';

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
    await _prefs.setDouble(_cropLeftKey, settings.cropRect.left);
    await _prefs.setDouble(_cropTopKey, settings.cropRect.top);
    await _prefs.setDouble(_cropRightKey, settings.cropRect.right);
    await _prefs.setDouble(_cropBottomKey, settings.cropRect.bottom);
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
      ),
      cropRect: CropRect(
        left: _prefs.getDouble(_cropLeftKey) ?? 0,
        top: _prefs.getDouble(_cropTopKey) ?? 0,
        right: _prefs.getDouble(_cropRightKey) ?? 0,
        bottom: _prefs.getDouble(_cropBottomKey) ?? 0,
      ),
    );
  }
}
