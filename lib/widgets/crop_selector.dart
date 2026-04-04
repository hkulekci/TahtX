import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../models/app_settings.dart';

class CropSelector extends StatefulWidget {
  final VoidCallback onDone;

  const CropSelector({super.key, required this.onDone});

  @override
  State<CropSelector> createState() => _CropSelectorState();
}

class _CropSelectorState extends State<CropSelector> {
  // 4 corners as fractions (0.0 - 1.0) of the widget size
  // Order: top-left, top-right, bottom-right, bottom-left
  late List<Offset> _corners;
  int? _draggingIndex;

  static const _labels = ['Sol Ust', 'Sag Ust', 'Sag Alt', 'Sol Alt'];

  @override
  void initState() {
    super.initState();
    final crop = context.read<SettingsProvider>().cropRegion;
    if (crop.isActive) {
      _corners = [
        Offset(crop.tlX, crop.tlY),
        Offset(crop.trX, crop.trY),
        Offset(crop.brX, crop.brY),
        Offset(crop.blX, crop.blY),
      ];
    } else {
      // Default: slightly inset rectangle
      _corners = [
        const Offset(0.15, 0.15),
        const Offset(0.85, 0.15),
        const Offset(0.85, 0.85),
        const Offset(0.15, 0.85),
      ];
    }
  }

  Offset _toPixel(Offset normalized, Size size) {
    return Offset(normalized.dx * size.width, normalized.dy * size.height);
  }

  Offset _toNormalized(Offset pixel, Size size) {
    return Offset(
      (pixel.dx / size.width).clamp(0.0, 1.0),
      (pixel.dy / size.height).clamp(0.0, 1.0),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scale = context.read<SettingsProvider>().scaleFactor;

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);

        return GestureDetector(
          onPanStart: (details) {
            final pos = details.localPosition;
            // Find closest corner within 40px
            double minDist = 40 * scale;
            int? closest;
            for (int i = 0; i < 4; i++) {
              final cp = _toPixel(_corners[i], size);
              final dist = (cp - pos).distance;
              if (dist < minDist) {
                minDist = dist;
                closest = i;
              }
            }
            _draggingIndex = closest;
          },
          onPanUpdate: (details) {
            if (_draggingIndex != null) {
              setState(() {
                _corners[_draggingIndex!] =
                    _toNormalized(details.localPosition, size);
              });
            }
          },
          onPanEnd: (_) => _draggingIndex = null,
          child: CustomPaint(
            size: size,
            painter: _CornerOverlayPainter(
              corners: _corners,
              size: size,
              scale: scale,
              labels: _labels,
            ),
            child: SizedBox.expand(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: EdgeInsets.only(bottom: 16 * scale),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ElevatedButton.icon(
                        onPressed: _apply,
                        icon: Icon(Icons.check, size: 20 * scale),
                        label: Text('Uygula',
                            style: TextStyle(fontSize: 14 * scale)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(
                            horizontal: 20 * scale,
                            vertical: 12 * scale,
                          ),
                        ),
                      ),
                      SizedBox(width: 16 * scale),
                      ElevatedButton.icon(
                        onPressed: _reset,
                        icon: Icon(Icons.refresh, size: 20 * scale),
                        label: Text('Sifirla',
                            style: TextStyle(fontSize: 14 * scale)),
                        style: ElevatedButton.styleFrom(
                          padding: EdgeInsets.symmetric(
                            horizontal: 20 * scale,
                            vertical: 12 * scale,
                          ),
                        ),
                      ),
                      SizedBox(width: 16 * scale),
                      ElevatedButton.icon(
                        onPressed: widget.onDone,
                        icon: Icon(Icons.close, size: 20 * scale),
                        label: Text('Iptal',
                            style: TextStyle(fontSize: 14 * scale)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(
                            horizontal: 20 * scale,
                            vertical: 12 * scale,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _apply() {
    final provider = context.read<SettingsProvider>();
    provider.updateCropRegion(CropRegion(
      tlX: _corners[0].dx, tlY: _corners[0].dy,
      trX: _corners[1].dx, trY: _corners[1].dy,
      blX: _corners[3].dx, blY: _corners[3].dy,
      brX: _corners[2].dx, brY: _corners[2].dy,
    ));
    widget.onDone();
  }

  void _reset() {
    context.read<SettingsProvider>().resetCrop();
    setState(() {
      _corners = [
        const Offset(0.15, 0.15),
        const Offset(0.85, 0.15),
        const Offset(0.85, 0.85),
        const Offset(0.15, 0.85),
      ];
    });
  }
}

class _CornerOverlayPainter extends CustomPainter {
  final List<Offset> corners;
  final Size size;
  final double scale;
  final List<String> labels;

  _CornerOverlayPainter({
    required this.corners,
    required this.size,
    required this.scale,
    required this.labels,
  });

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final pixelCorners = corners
        .map((c) => Offset(c.dx * canvasSize.width, c.dy * canvasSize.height))
        .toList();

    // Draw dark overlay outside the selection using path with even-odd fill
    final overlayPath = Path()..fillType = PathFillType.evenOdd;
    overlayPath.addRect(Offset.zero & canvasSize);
    overlayPath.moveTo(pixelCorners[0].dx, pixelCorners[0].dy);
    for (int i = 1; i < 4; i++) {
      overlayPath.lineTo(pixelCorners[i].dx, pixelCorners[i].dy);
    }
    overlayPath.close();

    canvas.drawPath(
      overlayPath,
      Paint()..color = Colors.black.withValues(alpha: 0.6),
    );

    // Draw selection border
    final borderPaint = Paint()
      ..color = Colors.yellow
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5 * scale;

    final selectionPath = Path();
    selectionPath.moveTo(pixelCorners[0].dx, pixelCorners[0].dy);
    for (int i = 1; i < 4; i++) {
      selectionPath.lineTo(pixelCorners[i].dx, pixelCorners[i].dy);
    }
    selectionPath.close();
    canvas.drawPath(selectionPath, borderPaint);

    // Draw corner handles and labels
    final handleRadius = 14.0 * scale;
    final handlePaint = Paint()..color = Colors.yellow;
    final handleBorderPaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    for (int i = 0; i < 4; i++) {
      final p = pixelCorners[i];

      // Handle circle
      canvas.drawCircle(p, handleRadius, handlePaint);
      canvas.drawCircle(p, handleRadius, handleBorderPaint);

      // Corner number
      final textPainter = TextPainter(
        text: TextSpan(
          text: '${i + 1}',
          style: TextStyle(
            color: Colors.black,
            fontSize: 12 * scale,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: ui.TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(p.dx - textPainter.width / 2, p.dy - textPainter.height / 2),
      );

      // Label near corner
      final labelPainter = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
            color: Colors.yellow,
            fontSize: 11 * scale,
            fontWeight: FontWeight.bold,
            shadows: const [Shadow(color: Colors.black, blurRadius: 3)],
          ),
        ),
        textDirection: ui.TextDirection.ltr,
      );
      labelPainter.layout();

      // Position label outside the corner
      double lx = p.dx, ly = p.dy;
      if (i == 0 || i == 3) lx -= labelPainter.width + handleRadius + 4;
      if (i == 1 || i == 2) lx += handleRadius + 4;
      if (i == 0 || i == 1) ly -= labelPainter.height + 2;
      if (i == 2 || i == 3) ly += 4;

      labelPainter.paint(canvas, Offset(lx, ly));
    }

    // Draw instruction text at top center
    final instructionPainter = TextPainter(
      text: TextSpan(
        text: 'Tahtanin 4 kosesini surukleyin',
        style: TextStyle(
          color: Colors.white,
          fontSize: 14 * scale,
          shadows: const [Shadow(color: Colors.black, blurRadius: 4)],
        ),
      ),
      textDirection: ui.TextDirection.ltr,
    );
    instructionPainter.layout();
    instructionPainter.paint(
      canvas,
      Offset((canvasSize.width - instructionPainter.width) / 2, 12 * scale),
    );
  }

  @override
  bool shouldRepaint(covariant _CornerOverlayPainter oldDelegate) => true;
}
