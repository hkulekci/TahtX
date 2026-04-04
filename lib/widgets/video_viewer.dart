import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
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
  Player? _player;
  VideoController? _videoController;
  String? _currentUrl;
  final TransformationController _transformController =
      TransformationController();

  @override
  void dispose() {
    _player?.dispose();
    _transformController.dispose();
    super.dispose();
  }

  void _initPlayer(String url) {
    _player?.dispose();

    _player = Player(
      configuration: const PlayerConfiguration(
        protocolWhitelist: ['rtsp', 'rtp', 'udp', 'tcp', 'http', 'https'],
      ),
    );

    _videoController = VideoController(
      _player!,
      configuration: const VideoControllerConfiguration(
        enableHardwareAcceleration: true,
      ),
    );

    _player!.open(Media(url));
    _currentUrl = url;

    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final cameraProvider = context.watch<CameraProvider>();
    final settingsProvider = context.watch<SettingsProvider>();
    final filters = settingsProvider.filterSettings;
    final crop = settingsProvider.cropRegion;

    if (!cameraProvider.isConnected || cameraProvider.streamUrl == null) {
      return _buildPlaceholder(cameraProvider);
    }

    final url = cameraProvider.streamUrl!;

    if (_currentUrl != url) {
      _initPlayer(url);
    }

    if (_videoController == null) {
      return const Center(child: CircularProgressIndicator());
    }

    Widget player = Video(
      controller: _videoController!,
      fill: Colors.black,
    );

    // Apply contrast/brightness via ColorFiltered matrix
    if (filters.contrast != 1.0 || filters.brightness != 1.0) {
      final c = filters.contrast;
      final b = (filters.brightness - 1.0) * 255;
      player = ColorFiltered(
        colorFilter: ColorFilter.matrix(<double>[
          c, 0, 0, 0, b,
          0, c, 0, 0, b,
          0, 0, c, 0, b,
          0, 0, 0, 1, 0,
        ]),
        child: player,
      );
    }

    // Apply color inversion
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

    // Apply perspective crop if active - fit without stretching
    if (crop.isActive) {
      player = _PerspectiveCropWidget(crop: crop, child: player);
    }

    // Wrap with InteractiveViewer for pinch-to-zoom and pan
    return GestureDetector(
      onDoubleTap: () {
        // Double tap to reset zoom
        _transformController.value = Matrix4.identity();
      },
      child: InteractiveViewer(
        transformationController: _transformController,
        minScale: 0.5,
        maxScale: 8.0,
        panEnabled: true,
        scaleEnabled: true,
        child: player,
      ),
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

/// Applies perspective transform and fits the result without stretching.
class _PerspectiveCropWidget extends StatefulWidget {
  final CropRegion crop;
  final Widget child;

  const _PerspectiveCropWidget({required this.crop, required this.child});

  @override
  State<_PerspectiveCropWidget> createState() => _PerspectiveCropWidgetState();
}

class _PerspectiveCropWidgetState extends State<_PerspectiveCropWidget> {
  final GlobalKey _key = GlobalKey();
  Size? _size;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureSize());
  }

  void _measureSize() {
    final box = _key.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      final newSize = box.size;
      if (_size != newSize) {
        setState(() => _size = newSize);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_size == null) {
      return KeyedSubtree(key: _key, child: widget.child);
    }

    final w = _size!.width;
    final h = _size!.height;
    final crop = widget.crop;

    final srcTL = Offset(crop.tlX * w, crop.tlY * h);
    final srcTR = Offset(crop.trX * w, crop.trY * h);
    final srcBL = Offset(crop.blX * w, crop.blY * h);
    final srcBR = Offset(crop.brX * w, crop.brY * h);

    // Compute crop region dimensions to preserve aspect ratio
    final cropWidth = ((srcTR - srcTL).distance + (srcBR - srcBL).distance) / 2;
    final cropHeight = ((srcBL - srcTL).distance + (srcBR - srcTR).distance) / 2;

    if (cropWidth < 1 || cropHeight < 1) return widget.child;

    final cropAspect = cropWidth / cropHeight;
    final screenAspect = w / h;

    // Fit: scale to fill without stretching
    double destW, destH, offsetX, offsetY;
    if (cropAspect > screenAspect) {
      // Crop is wider than screen -> fit to width
      destW = w;
      destH = w / cropAspect;
      offsetX = 0;
      offsetY = (h - destH) / 2;
    } else {
      // Crop is taller than screen -> fit to height
      destH = h;
      destW = h * cropAspect;
      offsetX = (w - destW) / 2;
      offsetY = 0;
    }

    final homography = _computeHomography(
      srcTL, srcTR, srcBR, srcBL,
      Offset(offsetX, offsetY),
      Offset(offsetX + destW, offsetY),
      Offset(offsetX + destW, offsetY + destH),
      Offset(offsetX, offsetY + destH),
    );

    return ClipRect(
      child: Transform(
        transform: homography,
        alignment: Alignment.topLeft,
        child: widget.child,
      ),
    );
  }

  Matrix4 _computeHomography(
    Offset s0, Offset s1, Offset s2, Offset s3,
    Offset d0, Offset d1, Offset d2, Offset d3,
  ) {
    final a = _quadToSquare(s0, s1, s2, s3);
    final b = _squareToQuad(d0, d1, d2, d3);
    final hh = _mul3x3(b, a);

    return Matrix4(
      hh[0], hh[3], 0, hh[6],
      hh[1], hh[4], 0, hh[7],
      0,     0,     1, 0,
      hh[2], hh[5], 0, hh[8],
    );
  }

  List<double> _squareToQuad(Offset p0, Offset p1, Offset p2, Offset p3) {
    final dx1 = p1.dx - p2.dx;
    final dx2 = p3.dx - p2.dx;
    final dx3 = p0.dx - p1.dx + p2.dx - p3.dx;
    final dy1 = p1.dy - p2.dy;
    final dy2 = p3.dy - p2.dy;
    final dy3 = p0.dy - p1.dy + p2.dy - p3.dy;

    final denom = dx1 * dy2 - dx2 * dy1;
    if (denom.abs() < 1e-10) return [1, 0, 0, 0, 1, 0, 0, 0, 1];

    final g = (dx3 * dy2 - dx2 * dy3) / denom;
    final h = (dx1 * dy3 - dx3 * dy1) / denom;

    return [
      p1.dx - p0.dx + g * p1.dx,
      p3.dx - p0.dx + h * p3.dx,
      p0.dx,
      p1.dy - p0.dy + g * p1.dy,
      p3.dy - p0.dy + h * p3.dy,
      p0.dy,
      g, h, 1.0,
    ];
  }

  List<double> _quadToSquare(Offset p0, Offset p1, Offset p2, Offset p3) {
    final s = _squareToQuad(p0, p1, p2, p3);
    return [
      s[4]*s[8]-s[5]*s[7], s[2]*s[7]-s[1]*s[8], s[1]*s[5]-s[2]*s[4],
      s[5]*s[6]-s[3]*s[8], s[0]*s[8]-s[2]*s[6], s[2]*s[3]-s[0]*s[5],
      s[3]*s[7]-s[4]*s[6], s[1]*s[6]-s[0]*s[7], s[0]*s[4]-s[1]*s[3],
    ];
  }

  List<double> _mul3x3(List<double> a, List<double> b) {
    return [
      a[0]*b[0]+a[1]*b[3]+a[2]*b[6], a[0]*b[1]+a[1]*b[4]+a[2]*b[7], a[0]*b[2]+a[1]*b[5]+a[2]*b[8],
      a[3]*b[0]+a[4]*b[3]+a[5]*b[6], a[3]*b[1]+a[4]*b[4]+a[5]*b[7], a[3]*b[2]+a[4]*b[5]+a[5]*b[8],
      a[6]*b[0]+a[7]*b[3]+a[8]*b[6], a[6]*b[1]+a[7]*b[4]+a[8]*b[7], a[6]*b[2]+a[7]*b[5]+a[8]*b[8],
    ];
  }
}
