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
  Rect _selection = Rect.zero;
  Offset? _startPoint;
  bool _isDragging = false;

  @override
  Widget build(BuildContext context) {
    final scale = context.read<SettingsProvider>().scaleFactor;

    return Stack(
      children: [
        // Semi-transparent overlay
        Positioned.fill(
          child: GestureDetector(
            onPanStart: (details) {
              setState(() {
                _startPoint = details.localPosition;
                _isDragging = true;
              });
            },
            onPanUpdate: (details) {
              if (_startPoint != null) {
                setState(() {
                  _selection = Rect.fromPoints(
                    _startPoint!,
                    details.localPosition,
                  );
                });
              }
            },
            onPanEnd: (_) {
              setState(() => _isDragging = false);
            },
            child: CustomPaint(
              painter: _CropOverlayPainter(
                selection: _selection,
                isDragging: _isDragging,
              ),
            ),
          ),
        ),
        // Action buttons
        Positioned(
          bottom: 16 * scale,
          left: 0,
          right: 0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton.icon(
                onPressed: _applySelection,
                icon: Icon(Icons.check, size: 20 * scale),
                label: Text('Uygula', style: TextStyle(fontSize: 14 * scale)),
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
                onPressed: _resetSelection,
                icon: Icon(Icons.refresh, size: 20 * scale),
                label: Text('Sifirla', style: TextStyle(fontSize: 14 * scale)),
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
                label: Text('Iptal', style: TextStyle(fontSize: 14 * scale)),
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
      ],
    );
  }

  void _applySelection() {
    if (_selection == Rect.zero) return;

    final size = context.size;
    if (size == null) return;

    // Convert pixel selection to crop values
    final provider = context.read<SettingsProvider>();
    final crop = CropRect(
      left: _selection.left.clamp(0, size.width),
      top: _selection.top.clamp(0, size.height),
      right: (size.width - _selection.right).clamp(0, size.width),
      bottom: (size.height - _selection.bottom).clamp(0, size.height),
    );

    provider.updateCropRect(crop);
    widget.onDone();
  }

  void _resetSelection() {
    final provider = context.read<SettingsProvider>();
    provider.resetCrop();
    setState(() {
      _selection = Rect.zero;
      _startPoint = null;
    });
  }
}

class _CropOverlayPainter extends CustomPainter {
  final Rect selection;
  final bool isDragging;

  _CropOverlayPainter({required this.selection, required this.isDragging});

  @override
  void paint(Canvas canvas, Size size) {
    final overlayPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.5)
      ..style = PaintingStyle.fill;

    if (selection == Rect.zero) {
      // No selection, show full overlay with instructions
      canvas.drawRect(Offset.zero & size, overlayPaint);

      final textPainter = TextPainter(
        text: const TextSpan(
          text: 'Tahta bolgesini secmek icin surukleyin',
          style: TextStyle(color: Colors.white, fontSize: 18),
        ),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(
          (size.width - textPainter.width) / 2,
          (size.height - textPainter.height) / 2,
        ),
      );
      return;
    }

    // Draw overlay outside selection
    final path = Path()
      ..addRect(Offset.zero & size)
      ..addRect(selection);
    // Use even-odd fill to cut out the selection
    canvas.drawPath(path, overlayPaint..style = PaintingStyle.fill);
    canvas.clipPath(Path()..addRect(Offset.zero & size));

    // Draw overlay with even-odd rule
    final overlayPath = Path()..fillType = PathFillType.evenOdd;
    overlayPath.addRect(Offset.zero & size);
    overlayPath.addRect(selection);
    canvas.drawPath(overlayPath, overlayPaint);

    // Draw selection border
    final borderPaint = Paint()
      ..color = isDragging ? Colors.yellow : Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRect(selection, borderPaint);

    // Draw corner handles
    const handleSize = 12.0;
    final handlePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    for (final corner in [
      selection.topLeft,
      selection.topRight,
      selection.bottomLeft,
      selection.bottomRight,
    ]) {
      canvas.drawCircle(corner, handleSize / 2, handlePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CropOverlayPainter oldDelegate) {
    return selection != oldDelegate.selection ||
        isDragging != oldDelegate.isDragging;
  }
}
