import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/camera_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/video_viewer.dart';
import '../widgets/image_filter_controls.dart';
import '../widgets/crop_selector.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _showCropSelector = false;
  bool _autoConnectAttempted = false;

  @override
  Widget build(BuildContext context) {
    final cameraProvider = context.watch<CameraProvider>();
    final settingsProvider = context.watch<SettingsProvider>();
    final scale = settingsProvider.scaleFactor;

    // Auto-connect on first build if settings exist
    if (!_autoConnectAttempted) {
      _autoConnectAttempted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _tryAutoConnect(cameraProvider, settingsProvider);
      });
    }

    return Scaffold(
      body: Stack(
        children: [
          // Video fills entire screen
          const Positioned.fill(
            child: VideoViewer(),
          ),
          // Crop selector overlay
          if (_showCropSelector)
            Positioned.fill(
              child: CropSelector(
                onDone: () => setState(() => _showCropSelector = false),
              ),
            ),
          // Menu button at top right
          Positioned(
            top: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: _buildMenuButton(
                  cameraProvider, settingsProvider, scale),
            ),
          ),
          // Connection status indicator at top left
          if (cameraProvider.state == CameraConnectionState.connecting)
            Positioned(
              top: 0,
              left: 0,
              child: SafeArea(
                bottom: false,
                child: Container(
                  margin: EdgeInsets.all(8 * scale),
                  padding: EdgeInsets.all(8 * scale),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: SizedBox(
                    width: 24 * scale,
                    height: 24 * scale,
                    child: const CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMenuButton(
    CameraProvider cameraProvider,
    SettingsProvider settingsProvider,
    double scale,
  ) {
    return Container(
      margin: EdgeInsets.all(8 * scale),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: PopupMenuButton<String>(
        icon: Icon(Icons.menu, color: Colors.white, size: 28 * scale),
        offset: Offset(0, 48 * scale),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        itemBuilder: (context) => [
          _menuItem(
            'connect',
            cameraProvider.isConnected ? Icons.videocam_off : Icons.videocam,
            cameraProvider.isConnected ? 'Baglanti Kes' : 'Baglan',
            scale,
            iconColor: cameraProvider.isConnected ? Colors.green : null,
          ),
          const PopupMenuDivider(),
          _menuItem('filters', Icons.tune, 'Filtreler', scale),
          _menuItem('crop', Icons.crop, 'Bolge Sec', scale,
              iconColor: settingsProvider.cropRegion.isActive
                  ? Colors.yellow
                  : null),
          const PopupMenuDivider(),
          _menuItem('settings', Icons.settings, 'Ayarlar', scale),
        ],
        onSelected: (value) {
          switch (value) {
            case 'connect':
              _handleConnect(cameraProvider, settingsProvider);
            case 'filters':
              _showFilterSheet(context);
            case 'crop':
              setState(() => _showCropSelector = !_showCropSelector);
            case 'settings':
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
          }
        },
      ),
    );
  }

  PopupMenuItem<String> _menuItem(
    String value,
    IconData icon,
    String label,
    double scale, {
    Color? iconColor,
  }) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 22 * scale, color: iconColor),
          SizedBox(width: 12 * scale),
          Text(label, style: TextStyle(fontSize: 15 * scale)),
        ],
      ),
    );
  }

  void _showFilterSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const ImageFilterControls(),
    );
  }

  void _tryAutoConnect(
    CameraProvider cameraProvider,
    SettingsProvider settingsProvider,
  ) {
    final camSettings = settingsProvider.cameraSettings;
    if (camSettings.isValid ||
        (camSettings.manualRtspUrl?.isNotEmpty ?? false)) {
      cameraProvider.connect(camSettings);
    }
  }

  void _handleConnect(
    CameraProvider cameraProvider,
    SettingsProvider settingsProvider,
  ) {
    if (cameraProvider.isConnected) {
      cameraProvider.disconnect();
    } else {
      final camSettings = settingsProvider.cameraSettings;
      if (!camSettings.isValid &&
          (camSettings.manualRtspUrl?.isEmpty ?? true)) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const SettingsScreen()),
        );
      } else {
        cameraProvider.connect(camSettings);
      }
    }
  }
}
