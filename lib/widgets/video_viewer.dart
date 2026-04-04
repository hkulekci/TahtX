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

  // Manual zoom/pan state
  double _scale = 1.0;
  double _prevScale = 1.0;
  Offset _offset = Offset.zero;
  Offset _prevOffset = Offset.zero;
  Offset _focalPoint = Offset.zero;

  @override
  void dispose() {
    _player?.dispose();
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

    // Low-latency RTSP: pass mpv options via Media extras
    _player!.open(
      Media(url, extras: {
        'demuxer-lavf-o': 'fflags=+nobuffer+fastseek',
        'demuxer-lavf-analyzeduration': '0',
        'demuxer-lavf-probesize': '500000',
      }),
    );

    // Set mpv properties via platform interface for low-latency
    final platform = _player!.platform;
    if (platform != null) {
      (platform as dynamic).setProperty('profile', 'low-latency');
      (platform as dynamic).setProperty('cache', 'no');
      (platform as dynamic).setProperty('cache-pause', 'no');
      (platform as dynamic).setProperty('rtsp-transport', 'tcp');
      (platform as dynamic).setProperty('untimed', 'yes');
      (platform as dynamic).setProperty('framedrop', 'vo');
    }
    _currentUrl = url;

    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final cameraProvider = context.watch<CameraProvider>();
    final settingsProvider = context.watch<SettingsProvider>();
    final filters = settingsProvider.filterSettings;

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

    final colorTheme = settingsProvider.colorTheme;
    final themeData = ColorThemeData.themes[colorTheme];

    // Build combined color matrix: contrast/brightness + color theme
    List<double>? colorMatrix;

    // Color theme matrix
    if (themeData?.matrix != null) {
      colorMatrix = themeData!.matrix;
    }

    // Contrast/brightness matrix
    if (filters.contrast != 1.0 || filters.brightness != 1.0) {
      final c = filters.contrast;
      final b = (filters.brightness - 1.0) * 255;
      final cbMatrix = <double>[
        c, 0, 0, 0, b,
        0, c, 0, 0, b,
        0, 0, c, 0, b,
        0, 0, 0, 1, 0,
      ];
      colorMatrix = colorMatrix != null
          ? _multiplyColorMatrix(colorMatrix, cbMatrix)
          : cbMatrix;
    }

    // Inversion matrix
    if (filters.inverted) {
      const invMatrix = <double>[
        -1, 0, 0, 0, 255,
        0, -1, 0, 0, 255,
        0, 0, -1, 0, 255,
        0, 0, 0, 1, 0,
      ];
      colorMatrix = colorMatrix != null
          ? _multiplyColorMatrix(colorMatrix, invMatrix)
          : invMatrix;
    }

    // Video widget - use wrapInView:false to avoid platform view issues
    Widget player = Video(
      controller: _videoController!,
      fill: Colors.black,
      controls: NoVideoControls,
    );

    // Apply combined color filter
    if (colorMatrix != null) {
      player = ColorFiltered(
        colorFilter: ColorFilter.matrix(colorMatrix),
        child: player,
      );
    }

    // Stack: video + gesture layer on top for zoom/pan
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewW = constraints.maxWidth;
        final viewH = constraints.maxHeight;
        final scaledW = viewW * _scale;
        final scaledH = viewH * _scale;

        // Clamp offset so video always covers the screen
        Offset clampOffset(Offset off, double s) {
          final maxOffX = 0.0;
          final minOffX = viewW - viewW * s;
          final maxOffY = 0.0;
          final minOffY = viewH - viewH * s;
          return Offset(
            off.dx.clamp(minOffX, maxOffX),
            off.dy.clamp(minOffY, maxOffY),
          );
        }

        final clampedOffset = clampOffset(_offset, _scale);

        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            // Video positioned with zoom offset and scale
            Positioned(
              left: clampedOffset.dx,
              top: clampedOffset.dy,
              width: scaledW,
              height: scaledH,
              child: player,
            ),
            // Gesture capture layer
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onScaleStart: (details) {
                  _prevScale = _scale;
                  _prevOffset = clampedOffset;
                  _focalPoint = details.focalPoint;
                },
                onScaleUpdate: (details) {
                  setState(() {
                    // Min scale 1.0 = no zoom out
                    final newScale =
                        (_prevScale * details.scale).clamp(1.0, 10.0);
                    // Zoom relative to focal point
                    final focalRatio = newScale / _prevScale;
                    final newOffsetX = _focalPoint.dx -
                        focalRatio * (_focalPoint.dx - _prevOffset.dx);
                    final newOffsetY = _focalPoint.dy -
                        focalRatio * (_focalPoint.dy - _prevOffset.dy);

                    _scale = newScale;
                    final rawOffset = Offset(newOffsetX, newOffsetY) +
                        (details.focalPoint - _focalPoint);
                    _offset = clampOffset(rawOffset, _scale);
                  });
                },
                onDoubleTap: () {
                  setState(() {
                    if (_scale > 1.1) {
                      _scale = 1.0;
                      _offset = Offset.zero;
                    } else {
                      _scale = 3.0;
                      _offset = clampOffset(
                        Offset(
                          -viewW * (_scale - 1) / 2,
                          -viewH * (_scale - 1) / 2,
                        ),
                        _scale,
                      );
                    }
                  });
                },
              ),
            ),
          ],
        );
      },
    );
  }

  /// Multiply two 4x5 color matrices (row-major, 4 rows x 5 cols)
  List<double> _multiplyColorMatrix(List<double> a, List<double> b) {
    final result = List<double>.filled(20, 0);
    for (int row = 0; row < 4; row++) {
      for (int col = 0; col < 5; col++) {
        double sum = 0;
        for (int k = 0; k < 4; k++) {
          sum += a[row * 5 + k] * b[k * 5 + col];
        }
        if (col == 4) sum += a[row * 5 + 4]; // add translation
        result[row * 5 + col] = sum;
      }
    }
    return result;
  }

  Widget _buildPlaceholder(CameraProvider provider) {
    final scale = context.read<SettingsProvider>().scaleFactor;

    IconData icon;
    String message;
    Color color;

    switch (provider.state) {
      case CameraConnectionState.disconnected:
        icon = Icons.videocam_off;
        message = 'Kameraya bağlanmak için\n"Bağlan" butonuna basın';
        color = Colors.grey;
      case CameraConnectionState.connecting:
        return const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Kameraya bağlanıyor...'),
            ],
          ),
        );
      case CameraConnectionState.error:
        icon = Icons.error_outline;
        message = provider.errorMessage ?? 'Bilinmeyen hata';
        color = Colors.red;
      case CameraConnectionState.connected:
        icon = Icons.videocam;
        message = 'Bağlantı kuruldu';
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
