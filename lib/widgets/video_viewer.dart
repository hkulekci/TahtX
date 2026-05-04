import 'dart:async';
import 'dart:ui' as ui;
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

  double _scale = 1.0;
  double _prevScale = 1.0;
  Offset _offset = Offset.zero;
  Offset _prevOffset = Offset.zero;
  Offset _focalPoint = Offset.zero;

  CropRegion? _appliedCrop;
  StreamSubscription? _widthSub;
  StreamSubscription? _heightSub;
  int _videoWidth = 0;
  int _videoHeight = 0;

  // Whiteboard shader
  ui.FragmentShader? _wbShader;
  bool _shaderLoading = false;

  @override
  void initState() {
    super.initState();
    _loadShader();
  }

  Future<void> _loadShader() async {
    if (_shaderLoading) return;
    _shaderLoading = true;
    try {
      final program = await ui.FragmentProgram.fromAsset(
        'shaders/whiteboard.frag',
      );
      if (mounted) {
        setState(() => _wbShader = program.fragmentShader());
      }
    } catch (e) {
      debugPrint('Shader yüklenemedi: $e');
    }
  }

  @override
  void dispose() {
    _widthSub?.cancel();
    _heightSub?.cancel();
    _player?.dispose();
    super.dispose();
  }

  void _initPlayer(String url) {
    _widthSub?.cancel();
    _heightSub?.cancel();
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

    // Listen for video dimensions to apply crop
    _widthSub = _player!.stream.width.listen((w) {
      if (w != null && w != _videoWidth) {
        _videoWidth = w;
        _reapplyCrop();
      }
    });
    _heightSub = _player!.stream.height.listen((h) {
      if (h != null && h != _videoHeight) {
        _videoHeight = h;
        _reapplyCrop();
      }
    });

    _player!.open(
      Media(url, extras: {
        'demuxer-lavf-o': 'fflags=+nobuffer+fastseek',
        'demuxer-lavf-analyzeduration': '0',
        'demuxer-lavf-probesize': '500000',
      }),
    );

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
    _appliedCrop = null;
    if (mounted) setState(() {});
  }

  /// Apply mpv crop filter based on CropRegion
  void _applyCropFilter(CropRegion crop) {
    if (_player == null) return;
    final platform = _player!.platform;
    if (platform == null) return;

    if (!crop.isActive) {
      // Remove crop filter
      (platform as dynamic).setProperty('vf', '');
      _appliedCrop = crop;
      return;
    }

    if (_videoWidth <= 0 || _videoHeight <= 0) return;

    // Calculate bounding box from 4 corners
    final minX = [crop.tlX, crop.trX, crop.blX, crop.brX]
        .reduce((a, b) => a < b ? a : b);
    final maxX = [crop.tlX, crop.trX, crop.blX, crop.brX]
        .reduce((a, b) => a > b ? a : b);
    final minY = [crop.tlY, crop.trY, crop.blY, crop.brY]
        .reduce((a, b) => a < b ? a : b);
    final maxY = [crop.tlY, crop.trY, crop.blY, crop.brY]
        .reduce((a, b) => a > b ? a : b);

    // Convert to pixel coordinates
    final x = (minX * _videoWidth).round();
    final y = (minY * _videoHeight).round();
    final w = ((maxX - minX) * _videoWidth).round();
    final h = ((maxY - minY) * _videoHeight).round();

    if (w < 10 || h < 10) return;

    // Apply mpv crop video filter: crop=w:h:x:y
    final cropFilter = 'crop=$w:$h:$x:$y';
    (platform as dynamic).setProperty('vf', cropFilter);
    _appliedCrop = crop;
  }

  void _reapplyCrop() {
    if (_appliedCrop != null && _appliedCrop!.isActive) {
      _applyCropFilter(_appliedCrop!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cameraProvider = context.watch<CameraProvider>();
    final settingsProvider = context.watch<SettingsProvider>();
    final filters = settingsProvider.filterSettings;
    final colorTheme = settingsProvider.colorTheme;
    final crop = settingsProvider.cropRegion;

    if (!cameraProvider.isConnected || cameraProvider.streamUrl == null) {
      return _buildPlaceholder(cameraProvider);
    }

    final url = cameraProvider.streamUrl!;
    if (_currentUrl != url) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _currentUrl != url) _initPlayer(url);
      });
    }

    if (_videoController == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_appliedCrop != crop) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _applyCropFilter(crop);
      });
    }

    Widget player = Video(
      controller: _videoController!,
      fill: Colors.black,
      controls: NoVideoControls,
    );

    // Step 1: Apply contrast/brightness FIRST (on original image)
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

    // Step 2: Apply inversion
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

    // Step 3: Apply color theme
    final themeData = ColorThemeData.themes[colorTheme];
    if (themeData?.matrix != null) {
      player = ColorFiltered(
        colorFilter: ColorFilter.matrix(themeData!.matrix!),
        child: player,
      );
    }

    // Step 4: Apply whiteboard enhancement shader
    if (filters.whiteboardMode && _wbShader != null) {
      player = _WhiteboardShaderWidget(
        shader: _wbShader!,
        threshold: filters.wbThreshold,
        sharpness: filters.wbSharpness,
        brightness: filters.wbBrightness,
        child: player,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewW = constraints.maxWidth;
        final viewH = constraints.maxHeight;
        final scaledW = viewW * _scale;
        final scaledH = viewH * _scale;

        Offset clampOffset(Offset off, double s) {
          return Offset(
            off.dx.clamp(viewW - viewW * s, 0.0),
            off.dy.clamp(viewH - viewH * s, 0.0),
          );
        }

        final clampedOffset = clampOffset(_offset, _scale);

        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(
              left: clampedOffset.dx,
              top: clampedOffset.dy,
              width: scaledW,
              height: scaledH,
              child: player,
            ),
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
                    final newScale =
                        (_prevScale * details.scale).clamp(1.0, 10.0);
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

/// Applies whiteboard enhancement GLSL shader
class _WhiteboardShaderWidget extends StatelessWidget {
  final ui.FragmentShader shader;
  final double threshold;
  final double sharpness;
  final double brightness;
  final Widget child;

  const _WhiteboardShaderWidget({
    required this.shader,
    required this.threshold,
    required this.sharpness,
    required this.brightness,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (rect) {
            shader
              ..setFloat(0, rect.width)   // uSize.x
              ..setFloat(1, rect.height)  // uSize.y
              ..setFloat(2, threshold)    // uThreshold
              ..setFloat(3, sharpness)    // uSharpness
              ..setFloat(4, brightness);  // uBrightness
            return shader;
          },
          child: child,
        );
      },
    );
  }
}
