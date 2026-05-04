import 'package:flutter/foundation.dart';
import '../models/app_settings.dart';
import '../models/camera_settings.dart';
import '../services/settings_service.dart';

class SettingsProvider extends ChangeNotifier {
  final SettingsService _service;
  AppSettings _appSettings = const AppSettings();
  CameraSettings _cameraSettings = const CameraSettings();

  SettingsProvider(this._service);

  AppSettings get appSettings => _appSettings;
  CameraSettings get cameraSettings => _cameraSettings;
  ImageFilterSettings get filterSettings => _appSettings.filterSettings;
  CropRegion get cropRegion => _appSettings.cropRegion;
  ColorTheme get colorTheme => _appSettings.colorTheme;
  UiSize get uiSize => _appSettings.uiSize;
  double get scaleFactor => _appSettings.scaleFactor;

  void loadSettings() {
    _appSettings = _service.loadAppSettings();
    _cameraSettings = _service.loadCameraSettings();
    notifyListeners();
  }

  Future<void> updateCameraSettings(CameraSettings settings) async {
    _cameraSettings = settings;
    await _service.saveCameraSettings(settings);
    notifyListeners();
  }

  Future<void> updateUiSize(UiSize size) async {
    _appSettings = _appSettings.copyWith(uiSize: size);
    await _service.saveAppSettings(_appSettings);
    notifyListeners();
  }

  Future<void> updateFilterSettings(ImageFilterSettings settings) async {
    _appSettings = _appSettings.copyWith(
      filterSettings: settings,
      activePreset: FilterPreset.normal,
    );
    await _service.saveAppSettings(_appSettings);
    notifyListeners();
  }

  Future<void> applyPreset(FilterPreset preset) async {
    _appSettings = _appSettings.copyWith(
      activePreset: preset,
      filterSettings: ImageFilterSettings.fromPreset(preset),
    );
    await _service.saveAppSettings(_appSettings);
    notifyListeners();
  }

  Future<void> updateContrast(double value) async {
    await updateFilterSettings(filterSettings.copyWith(contrast: value));
  }

  Future<void> updateBrightness(double value) async {
    await updateFilterSettings(filterSettings.copyWith(brightness: value));
  }

  Future<void> updateSharpness(double value) async {
    await updateFilterSettings(filterSettings.copyWith(sharpness: value));
  }

  Future<void> updateHue(double value) async {
    await updateFilterSettings(filterSettings.copyWith(hue: value));
  }

  Future<void> toggleWhiteboardMode() async {
    await updateFilterSettings(
        filterSettings.copyWith(whiteboardMode: !filterSettings.whiteboardMode));
  }

  Future<void> updateWbThreshold(double value) async {
    await updateFilterSettings(filterSettings.copyWith(wbThreshold: value));
  }

  Future<void> updateWbSharpness(double value) async {
    await updateFilterSettings(filterSettings.copyWith(wbSharpness: value));
  }

  Future<void> updateWbBrightness(double value) async {
    await updateFilterSettings(filterSettings.copyWith(wbBrightness: value));
  }

  Future<void> toggleInverted() async {
    await updateFilterSettings(
        filterSettings.copyWith(inverted: !filterSettings.inverted));
  }

  Future<void> updateColorTheme(ColorTheme theme) async {
    _appSettings = _appSettings.copyWith(colorTheme: theme);
    await _service.saveAppSettings(_appSettings);
    notifyListeners();
  }

  Future<void> updateCropRegion(CropRegion region) async {
    _appSettings = _appSettings.copyWith(cropRegion: region);
    await _service.saveAppSettings(_appSettings);
    notifyListeners();
  }

  Future<void> resetCrop() async {
    await updateCropRegion(CropRegion.none);
  }
}
