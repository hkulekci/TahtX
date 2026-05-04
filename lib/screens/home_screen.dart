import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  bool _menuOpen = false;
  bool _autoConnectAttempted = false;

  @override
  void initState() {
    super.initState();
    // Force landscape on every screen entry
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  Widget build(BuildContext context) {
    final cameraProvider = context.watch<CameraProvider>();
    final settingsProvider = context.watch<SettingsProvider>();
    final scale = settingsProvider.scaleFactor;

    if (!_autoConnectAttempted) {
      _autoConnectAttempted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _tryAutoConnect(cameraProvider, settingsProvider);
      });
    }

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: VideoViewer()),
          if (_showCropSelector)
            Positioned.fill(
              child: CropSelector(
                onDone: () => setState(() => _showCropSelector = false),
              ),
            ),
          // Right edge: toggle button + menu panel flush to edge
          Positioned(
            top: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              left: false,
              right: false,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildToggleButton(cameraProvider, scale),
                  if (_menuOpen)
                    _buildMenuPanel(cameraProvider, settingsProvider, scale),
                ],
              ),
            ),
          ),
          // Connection status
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

  Widget _buildToggleButton(CameraProvider cameraProvider, double scale) {
    return GestureDetector(
      onTap: () => setState(() => _menuOpen = !_menuOpen),
      child: Container(
        margin: EdgeInsets.only(top: 8 * scale),
        padding: EdgeInsets.symmetric(
          vertical: 12 * scale,
          horizontal: 6 * scale,
        ),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _menuOpen ? Icons.chevron_left : Icons.chevron_right,
              color: Colors.white,
              size: 24 * scale,
            ),
            if (!_menuOpen && cameraProvider.isConnected)
              Padding(
                padding: EdgeInsets.only(top: 4 * scale),
                child: Icon(Icons.circle,
                    color: Colors.green, size: 10 * scale),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuPanel(
    CameraProvider cameraProvider,
    SettingsProvider settingsProvider,
    double scale,
  ) {
    return Container(
      margin: EdgeInsets.only(top: 8 * scale),
      padding: EdgeInsets.symmetric(
        vertical: 8 * scale,
        horizontal: 4 * scale,
      ),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.7),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(12),
          bottomLeft: Radius.circular(12),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _menuButton(
            icon: cameraProvider.isConnected
                ? Icons.videocam_off
                : Icons.videocam,
            label: cameraProvider.isConnected ? 'Kes' : 'Bağlan',
            scale: scale,
            color: cameraProvider.isConnected ? Colors.green : Colors.white,
            onTap: () => _handleConnect(cameraProvider, settingsProvider),
          ),
          _menuDivider(scale),
          _menuButton(
            icon: Icons.tune,
            label: 'Filtreler',
            scale: scale,
            onTap: () => _showFilterSheet(context),
          ),
          _menuButton(
            icon: Icons.crop,
            label: 'Bölge',
            scale: scale,
            color: settingsProvider.cropRegion.isActive
                ? Colors.yellow
                : Colors.white,
            onTap: () =>
                setState(() => _showCropSelector = !_showCropSelector),
          ),
          _menuDivider(scale),
          _menuButton(
            icon: Icons.settings,
            label: 'Ayarlar',
            scale: scale,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _menuButton({
    required IconData icon,
    required String label,
    required double scale,
    required VoidCallback onTap,
    Color color = Colors.white,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: EdgeInsets.symmetric(
          vertical: 8 * scale,
          horizontal: 10 * scale,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 24 * scale),
            SizedBox(height: 2 * scale),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 10 * scale,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuDivider(double scale) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4 * scale),
      child: Container(
        width: 30 * scale,
        height: 1,
        color: Colors.grey.shade600,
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
