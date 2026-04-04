import 'package:flutter/foundation.dart';
import '../models/camera_settings.dart';
import '../services/onvif_service.dart';

enum CameraConnectionState { disconnected, connecting, connected, error }

class CameraProvider extends ChangeNotifier {
  final OnvifService _onvifService;

  CameraConnectionState _state = CameraConnectionState.disconnected;
  String? _streamUrl;
  String? _errorMessage;
  List<OnvifProfile> _profiles = [];

  CameraProvider(this._onvifService);

  CameraConnectionState get state => _state;
  String? get streamUrl => _streamUrl;
  String? get errorMessage => _errorMessage;
  List<OnvifProfile> get profiles => _profiles;
  bool get isConnected => _state == CameraConnectionState.connected;

  Future<void> connect(CameraSettings settings) async {
    if (!settings.isValid && settings.manualRtspUrl == null) {
      _state = CameraConnectionState.error;
      _errorMessage = 'Kamera ayarlari eksik';
      notifyListeners();
      return;
    }

    // If manual RTSP URL is provided, use it directly
    if (settings.manualRtspUrl != null &&
        settings.manualRtspUrl!.isNotEmpty) {
      _state = CameraConnectionState.connected;
      _streamUrl = settings.manualRtspUrl;
      _errorMessage = null;
      notifyListeners();
      return;
    }

    _state = CameraConnectionState.connecting;
    _errorMessage = null;
    _onvifService.resetCache();
    notifyListeners();

    try {
      // First try to get profiles
      _profiles = await _onvifService.getProfiles(settings);

      // Get the best stream URI
      final uri = await _onvifService.getBestStreamUri(settings);
      _streamUrl = uri;
      _state = CameraConnectionState.connected;
      _errorMessage = null;
    } on OnvifException catch (e) {
      _state = CameraConnectionState.error;
      _errorMessage = e.message;
      _streamUrl = null;
    } catch (e) {
      _state = CameraConnectionState.error;
      _errorMessage = 'Baglanti hatasi: $e';
      _streamUrl = null;
    }

    notifyListeners();
  }

  Future<void> connectWithProfile(
      CameraSettings settings, String profileToken) async {
    _state = CameraConnectionState.connecting;
    _errorMessage = null;
    notifyListeners();

    try {
      final uri =
          await _onvifService.getStreamUri(settings, profileToken);
      _streamUrl = uri;
      _state = CameraConnectionState.connected;
      _errorMessage = null;
    } catch (e) {
      _state = CameraConnectionState.error;
      _errorMessage = 'Baglanti hatasi: $e';
      _streamUrl = null;
    }

    notifyListeners();
  }

  void disconnect() {
    _state = CameraConnectionState.disconnected;
    _streamUrl = null;
    _errorMessage = null;
    _profiles = [];
    notifyListeners();
  }

  void setManualUrl(String url) {
    _streamUrl = url;
    _state = CameraConnectionState.connected;
    _errorMessage = null;
    notifyListeners();
  }
}
