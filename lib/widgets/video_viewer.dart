import 'package:flutter/material.dart';
import 'package:flutter_vlc_player/flutter_vlc_player.dart';
import 'package:provider/provider.dart';
import '../providers/camera_provider.dart';
import '../providers/settings_provider.dart';
import '../models/app_settings.dart';

class VideoViewer extends StatefulWidget {
  const VideoViewer({super.key});

  @override
  State<VideoViewer> createState() => _VideoViewerState();
}

class _VideoViewerState extends State<VideoViewer> {
  VlcPlayerController? _controller;
  String? _currentUrl;
  final TransformationController _transformController =
      TransformationController();

  @override
  void dispose() {
    _controller?.stop();
    _controller?.dispose();
    _transformController.dispose();
    super.dispose();
  }

  void _initPlayer(String url, ImageFilterSettings filters, CropRect crop) {
    _controller?.stop();
    _controller?.dispose();

    final options = <String>[
      '--network-caching=300',
      '--rtsp-caching=150',
      '--live-caching=150',
      '--clock-jitter=0',
      '--clock-synchro=0',
      '--video-filter=adjust',
      '--contrast=${filters.contrast}',
      '--brightness=${filters.brightness}',
      '--hue=${filters.hue.toInt()}',
    ];

    if (filters.sharpness > 0) {
      options.addAll([
        '--video-filter=sharpen',
        '--sharpen-sigma=${filters.sharpness}',
      ]);
    }

    if (crop.isActive) {
      options.add(
        '--crop=${crop.left.toInt()}x${crop.top.toInt()}+${crop.right.toInt()}+${crop.bottom.toInt()}',
      );
    }

    _controller = VlcPlayerController.network(
      url,
      hwAcc: HwAcc.full,
      autoPlay: true,
      options: VlcPlayerOptions(
        advanced: VlcAdvancedOptions(options),
      ),
    );

    _currentUrl = url;
  }

  @override
  Widget build(BuildContext context) {
    final cameraProvider = context.watch<CameraProvider>();
    final settingsProvider = context.watch<SettingsProvider>();
    final filters = settingsProvider.filterSettings;
    final crop = settingsProvider.cropRect;

    if (!cameraProvider.isConnected || cameraProvider.streamUrl == null) {
      return _buildPlaceholder(cameraProvider);
    }

    final url = cameraProvider.streamUrl!;

    // Reinitialize if URL changed
    if (_currentUrl != url) {
      _initPlayer(url, filters, crop);
    }

    Widget player = VlcPlayer(
      controller: _controller!,
      aspectRatio: 16 / 9,
      placeholder: const Center(
        child: CircularProgressIndicator(),
      ),
    );

    // Apply color inversion via ColorFiltered
    if (filters.inverted) {
      player = ColorFiltered(
        colorFilter: const ColorFilter.matrix(<double>[
          -1, 0, 0, 0, 255,
          0, -1, 0, 0, 255,
          0, 0, -1, 0, 255,
          0, 0, 0, 1, 0,
        ]),
        child: player,
      );
    }

    // Wrap with InteractiveViewer for pinch-to-zoom and pan
    return InteractiveViewer(
      transformationController: _transformController,
      minScale: 1.0,
      maxScale: 5.0,
      child: player,
    );
  }

  Widget _buildPlaceholder(CameraProvider provider) {
    final scale = context.read<SettingsProvider>().scaleFactor;

    IconData icon;
    String message;
    Color color;

    switch (provider.state) {
      case CameraConnectionState.disconnected:
        icon = Icons.videocam_off;
        message = 'Kameraya baglanmak icin\n"Baglan" butonuna basin';
        color = Colors.grey;
      case CameraConnectionState.connecting:
        return const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Kameraya baglaniyor...'),
            ],
          ),
        );
      case CameraConnectionState.error:
        icon = Icons.error_outline;
        message = provider.errorMessage ?? 'Bilinmeyen hata';
        color = Colors.red;
      case CameraConnectionState.connected:
        icon = Icons.videocam;
        message = 'Baglanti kuruldu';
        color = Colors.green;
    }

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 64 * scale, color: color),
          SizedBox(height: 16 * scale),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16 * scale,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
