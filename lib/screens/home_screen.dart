import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/camera_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/video_viewer.dart';
import '../widgets/image_filter_controls.dart';
import '../widgets/crop_selector.dart';
import '../widgets/accessible_button.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _showFilters = true;
  bool _showCropSelector = false;

  @override
  Widget build(BuildContext context) {
    final cameraProvider = context.watch<CameraProvider>();
    final settingsProvider = context.watch<SettingsProvider>();
    final scale = settingsProvider.scaleFactor;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Top toolbar
            _buildToolbar(cameraProvider, settingsProvider, scale),
            // Video area
            Expanded(
              child: Stack(
                children: [
                  const VideoViewer(),
                  if (_showCropSelector)
                    CropSelector(
                      onDone: () => setState(() => _showCropSelector = false),
                    ),
                ],
              ),
            ),
            // Bottom filter controls
            if (_showFilters) const ImageFilterControls(),
          ],
        ),
      ),
    );
  }

  Widget _buildToolbar(
    CameraProvider cameraProvider,
    SettingsProvider settingsProvider,
    double scale,
  ) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8 * scale, vertical: 4 * scale),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      child: Row(
        children: [
          // Connect/Disconnect button
          AccessibleButton(
            icon: cameraProvider.isConnected
                ? Icons.videocam_off
                : Icons.videocam,
            label: cameraProvider.isConnected ? 'Kes' : 'Baglan',
            isActive: cameraProvider.isConnected,
            activeColor: Colors.green,
            onPressed: () => _handleConnect(cameraProvider, settingsProvider),
          ),
          SizedBox(width: 4 * scale),
          // Filters toggle
          AccessibleButton(
            icon: Icons.tune,
            label: 'Filtreler',
            isActive: _showFilters,
            onPressed: () => setState(() => _showFilters = !_showFilters),
          ),
          SizedBox(width: 4 * scale),
          // Crop selector
          AccessibleButton(
            icon: Icons.crop,
            label: 'Bolge Sec',
            isActive: _showCropSelector,
            onPressed: () =>
                setState(() => _showCropSelector = !_showCropSelector),
          ),
          SizedBox(width: 4 * scale),
          // Reset crop
          if (settingsProvider.cropRect.isActive) ...[
            AccessibleButton(
              icon: Icons.crop_free,
              label: 'Sifirla',
              onPressed: () => settingsProvider.resetCrop(),
            ),
            SizedBox(width: 4 * scale),
          ],
          const Spacer(),
          // Connection status
          if (cameraProvider.state == CameraConnectionState.connecting)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 8 * scale),
              child: SizedBox(
                width: 20 * scale,
                height: 20 * scale,
                child: const CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          if (cameraProvider.isConnected)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 8 * scale),
              child: Icon(Icons.circle, color: Colors.green, size: 12 * scale),
            ),
          // Settings
          AccessibleButton(
            icon: Icons.settings,
            label: 'Ayarlar',
            onPressed: () {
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

  void _handleConnect(
    CameraProvider cameraProvider,
    SettingsProvider settingsProvider,
  ) {
    if (cameraProvider.isConnected) {
      cameraProvider.disconnect();
    } else {
      final camSettings = settingsProvider.cameraSettings;
      if (!camSettings.isValid && (camSettings.manualRtspUrl?.isEmpty ?? true)) {
        // No settings, open settings screen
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
