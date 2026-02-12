import 'package:flutter/material.dart';

import '../models/models.dart';
import '../providers/canvas_state.dart';

/// Custom painter for rendering label elements on the canvas
class LabelCanvasPainter extends CustomPainter {
  final LabelConfig config;
  final List<LabelElement> elements;
  final LabelElement? selectedElement;
  final bool showGrid;
  final int gridSize;
  final double zoom;
  final List<AlignmentGuide> alignmentGuides;

  LabelCanvasPainter({
    required this.config,
    required this.elements,
    this.selectedElement,
    this.showGrid = true,
    this.gridSize = 20,
    this.zoom = 1.0,
    this.alignmentGuides = const [],
  });

  @override
  void paint(Canvas canvas, Size size) {
    final canvasWidth = config.widthInDots.toDouble();
    final canvasHeight = config.heightInDots.toDouble();

    // Draw label background
    final labelPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawRect(Rect.fromLTWH(0, 0, canvasWidth, canvasHeight), labelPaint);

    // Draw label border
    final borderPaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, canvasWidth, canvasHeight),
      borderPaint,
    );

    // Draw center lines (subtle)
    _drawCenterLines(canvas, canvasWidth, canvasHeight);

    // Draw grid
    if (showGrid) {
      _drawGrid(canvas, canvasWidth, canvasHeight);
    }

    // Sort elements by layer order and draw
    final sortedElements = List<LabelElement>.from(elements)
      ..sort((a, b) => a.layerOrder.compareTo(b.layerOrder));

    for (final element in sortedElements) {
      _drawElement(canvas, element);
    }

    // Draw alignment guides
    _drawAlignmentGuides(canvas);

    // Draw transform controls for selected element
    if (selectedElement != null) {
      canvas.save();
      if (selectedElement!.rotation.degrees != 0) {
        final rect = Rect.fromLTWH(
          selectedElement!.x.toDouble(),
          selectedElement!.y.toDouble(),
          selectedElement!.width.toDouble(),
          selectedElement!.height.toDouble(),
        );
        canvas.translate(rect.center.dx, rect.center.dy);
        canvas.rotate(selectedElement!.rotation.degrees * 3.14159 / 180);
        canvas.translate(-rect.center.dx, -rect.center.dy);
      }
      _drawTransformControls(canvas, selectedElement!);
      canvas.restore();
    }
  }

  void _drawCenterLines(Canvas canvas, double width, double height) {
    final paint = Paint()
      ..color = Colors.pink.withValues(alpha: 0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    // Vertical center
    canvas.drawLine(Offset(width / 2, 0), Offset(width / 2, height), paint);
    // Horizontal center
    canvas.drawLine(Offset(0, height / 2), Offset(width, height / 2), paint);
  }

  void _drawAlignmentGuides(Canvas canvas) {
    final paint = Paint()
      ..color = Colors.pink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (final guide in alignmentGuides) {
      if (guide.type == AlignmentGuideType.vertical) {
        canvas.drawLine(
          Offset(guide.position, guide.start),
          Offset(guide.position, guide.end),
          paint,
        );
      } else {
        canvas.drawLine(
          Offset(guide.start, guide.position),
          Offset(guide.end, guide.position),
          paint,
        );
      }
    }
  }

  void _drawGrid(Canvas canvas, double width, double height) {
    final gridPaint = Paint()
      ..color = Colors.grey.withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5;

    // Vertical lines
    for (double x = 0; x <= width; x += gridSize) {
      canvas.drawLine(Offset(x, 0), Offset(x, height), gridPaint);
    }

    // Horizontal lines
    for (double y = 0; y <= height; y += gridSize) {
      canvas.drawLine(Offset(0, y), Offset(width, y), gridPaint);
    }
  }

  void _drawElement(Canvas canvas, LabelElement element) {
    final rect = Rect.fromLTWH(
      element.x.toDouble(),
      element.y.toDouble(),
      element.width.toDouble(),
      element.height.toDouble(),
    );

    // Apply rotation transformation if element is rotated
    canvas.save();
    if (element.rotation.degrees != 0) {
      canvas.translate(rect.center.dx, rect.center.dy);
      canvas.rotate(element.rotation.degrees * 3.14159 / 180);
      canvas.translate(-rect.center.dx, -rect.center.dy);
    }

    switch (element.type) {
      case ElementType.text:
        _drawTextElement(canvas, element as TextElement, rect);
        break;
      case ElementType.barcode:
        _drawBarcodeElement(canvas, element as BarcodeElement, rect);
        break;
      case ElementType.qrCode:
        _drawQRCodeElement(canvas, element as QRCodeElement, rect);
        break;
      case ElementType.image:
        _drawImageElement(canvas, element as ImageElement, rect);
        break;
      case ElementType.line:
        _drawLineElement(canvas, element as LineElement, rect);
        break;
      case ElementType.rectangle:
        _drawRectangleElement(canvas, element as RectangleElement, rect);
        break;
    }

    // Draw element bounds if selected
    if (element.isSelected) {
      final selectionPaint = Paint()
        ..color = Colors.blue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      canvas.drawRect(rect, selectionPaint);
    }

    canvas.restore();
  }

  void _drawTextElement(Canvas canvas, TextElement element, Rect rect) {
    final textStyle = TextStyle(
      color: element.reversePrint ? Colors.white : Colors.black,
      fontSize: element.fontSize.toDouble() * 0.8, // Scale for display
      fontFamily: 'monospace',
    );

    // Draw background for reverse print
    if (element.reversePrint) {
      final bgPaint = Paint()
        ..color = Colors.black
        ..style = PaintingStyle.fill;
      canvas.drawRect(rect, bgPaint);
    }

    final textSpan = TextSpan(text: element.content, style: textStyle);
    final textPainter = TextPainter(
      text: textSpan,
      textDirection: TextDirection.ltr,
    );
    textPainter.layout(maxWidth: rect.width);

    // Draw text at top-left (rotation is already applied by parent)
    textPainter.paint(canvas, rect.topLeft);
  }

  void _drawBarcodeElement(Canvas canvas, BarcodeElement element, Rect rect) {
    // Draw barcode representation
    final barPaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.fill;

    final bgPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    canvas.drawRect(rect, bgPaint);

    // Simulate barcode pattern
    final barWidth = rect.width / (element.data.length * 2 + 10);
    double x = rect.left + barWidth;

    for (int i = 0; i < element.data.length * 2; i++) {
      if (i % 2 == 0) {
        canvas.drawRect(
          Rect.fromLTWH(
            x,
            rect.top,
            barWidth * (i % 3 + 1),
            element.barcodeHeight.toDouble(),
          ),
          barPaint,
        );
      }
      x += barWidth * (i % 3 + 1);
      if (x > rect.right - barWidth) break;
    }

    // Draw text below barcode if enabled
    if (element.showText) {
      final textStyle = TextStyle(
        color: Colors.black,
        fontSize: 12,
        fontFamily: 'monospace',
      );
      final textSpan = TextSpan(text: element.data, style: textStyle);
      final textPainter = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(
          rect.left + (rect.width - textPainter.width) / 2,
          rect.top + element.barcodeHeight + 2,
        ),
      );
    }
  }

  void _drawQRCodeElement(Canvas canvas, QRCodeElement element, Rect rect) {
    final paint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.fill;

    final bgPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    canvas.drawRect(rect, bgPaint);

    // Draw simplified QR code pattern
    final moduleSize = rect.width / 21; // QR code is typically 21x21 modules

    // Draw finder patterns (corners)
    _drawFinderPattern(canvas, rect.topLeft, moduleSize, paint);
    _drawFinderPattern(
      canvas,
      Offset(rect.right - 7 * moduleSize, rect.top),
      moduleSize,
      paint,
    );
    _drawFinderPattern(
      canvas,
      Offset(rect.left, rect.bottom - 7 * moduleSize),
      moduleSize,
      paint,
    );

    // Draw some random data modules
    for (int i = 8; i < 13; i++) {
      for (int j = 8; j < 13; j++) {
        if ((i + j) % 2 == 0) {
          canvas.drawRect(
            Rect.fromLTWH(
              rect.left + i * moduleSize,
              rect.top + j * moduleSize,
              moduleSize,
              moduleSize,
            ),
            paint,
          );
        }
      }
    }
  }

  void _drawFinderPattern(
    Canvas canvas,
    Offset topLeft,
    double moduleSize,
    Paint paint,
  ) {
    // Outer square
    canvas.drawRect(
      Rect.fromLTWH(topLeft.dx, topLeft.dy, 7 * moduleSize, 7 * moduleSize),
      paint,
    );

    // White middle
    final whitePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTWH(
        topLeft.dx + moduleSize,
        topLeft.dy + moduleSize,
        5 * moduleSize,
        5 * moduleSize,
      ),
      whitePaint,
    );

    // Inner black square
    canvas.drawRect(
      Rect.fromLTWH(
        topLeft.dx + 2 * moduleSize,
        topLeft.dy + 2 * moduleSize,
        3 * moduleSize,
        3 * moduleSize,
      ),
      paint,
    );
  }

  void _drawImageElement(Canvas canvas, ImageElement element, Rect rect) {
    final borderPaint = Paint()
      ..color = Colors.grey
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final bgPaint = Paint()
      ..color = Colors.grey.shade200
      ..style = PaintingStyle.fill;

    canvas.drawRect(rect, bgPaint);
    canvas.drawRect(rect, borderPaint);

    // Draw image icon placeholder
    final iconPaint = Paint()
      ..color = Colors.grey.shade400
      ..style = PaintingStyle.fill;

    final iconSize = rect.width.clamp(20.0, 50.0);
    final iconRect = Rect.fromCenter(
      center: rect.center,
      width: iconSize,
      height: iconSize,
    );

    // Simple image icon
    final path = Path();
    path.moveTo(iconRect.left, iconRect.bottom);
    path.lineTo(iconRect.left + iconRect.width * 0.3, iconRect.center.dy);
    path.lineTo(iconRect.center.dx, iconRect.top + iconRect.height * 0.6);
    path.lineTo(iconRect.right - iconRect.width * 0.2, iconRect.center.dy);
    path.lineTo(iconRect.right, iconRect.bottom);
    path.close();
    canvas.drawPath(path, iconPaint);

    // Draw sun
    canvas.drawCircle(
      Offset(
        iconRect.right - iconRect.width * 0.25,
        iconRect.top + iconRect.height * 0.25,
      ),
      iconRect.width * 0.12,
      iconPaint,
    );
  }

  void _drawLineElement(Canvas canvas, LineElement element, Rect rect) {
    final paint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = element.thickness.toDouble();

    if (element.isHorizontal) {
      canvas.drawLine(
        Offset(rect.left, rect.center.dy),
        Offset(rect.right, rect.center.dy),
        paint,
      );
    } else {
      canvas.drawLine(
        Offset(rect.center.dx, rect.top),
        Offset(rect.center.dx, rect.bottom),
        paint,
      );
    }
  }

  void _drawRectangleElement(
    Canvas canvas,
    RectangleElement element,
    Rect rect,
  ) {
    final paint = Paint()
      ..color = Colors.black
      ..style = element.filled ? PaintingStyle.fill : PaintingStyle.stroke
      ..strokeWidth = element.borderThickness.toDouble();

    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(element.cornerRadius.toDouble()),
    );
    canvas.drawRRect(rrect, paint);
  }

  void _drawTransformControls(Canvas canvas, LabelElement element) {
    final rect = Rect.fromLTWH(
      element.x.toDouble(),
      element.y.toDouble(),
      element.width.toDouble(),
      element.height.toDouble(),
    );

    // Colors for transform controls
    const primaryColor = Color(0xFF0D99FF); // Figma-style blue
    const handleFillColor = Colors.white;

    // Bounding box
    final boundingBoxPaint = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRect(rect, boundingBoxPaint);

    // Handle paints
    final handleFillPaint = Paint()
      ..color = handleFillColor
      ..style = PaintingStyle.fill;

    final handleStrokePaint = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    const cornerHandleSize = 16.0;
    const sideHandleWidth = 14.0;
    const sideHandleHeight = 6.0;

    // Corner handles (squares)
    final cornerHandles = [
      rect.topLeft,
      rect.topRight,
      rect.bottomLeft,
      rect.bottomRight,
    ];

    for (final corner in cornerHandles) {
      final handleRect = Rect.fromCenter(
        center: corner,
        width: cornerHandleSize,
        height: cornerHandleSize,
      );
      canvas.drawRect(handleRect, handleFillPaint);
      canvas.drawRect(handleRect, handleStrokePaint);
    }

    // Side handles (rectangles)
    // Top handle
    final topHandle = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: rect.topCenter,
        width: sideHandleWidth,
        height: sideHandleHeight,
      ),
      const Radius.circular(2),
    );
    canvas.drawRRect(topHandle, handleFillPaint);
    canvas.drawRRect(topHandle, handleStrokePaint);

    // Bottom handle
    final bottomHandle = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: rect.bottomCenter,
        width: sideHandleWidth,
        height: sideHandleHeight,
      ),
      const Radius.circular(2),
    );
    canvas.drawRRect(bottomHandle, handleFillPaint);
    canvas.drawRRect(bottomHandle, handleStrokePaint);

    // Left handle
    final leftHandle = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: rect.centerLeft,
        width: sideHandleHeight,
        height: sideHandleWidth,
      ),
      const Radius.circular(2),
    );
    canvas.drawRRect(leftHandle, handleFillPaint);
    canvas.drawRRect(leftHandle, handleStrokePaint);

    // Right handle
    final rightHandle = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: rect.centerRight,
        width: sideHandleHeight,
        height: sideHandleWidth,
      ),
      const Radius.circular(2),
    );
    canvas.drawRRect(rightHandle, handleFillPaint);
    canvas.drawRRect(rightHandle, handleStrokePaint);

    // Rotation handle (circle above the element)
    const rotationHandleDistance = 30.0;
    const rotationHandleRadius = 8.0;

    final rotationHandleCenter = Offset(
      rect.center.dx,
      rect.top - rotationHandleDistance,
    );

    // Connection line to rotation handle
    final linePaint = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawLine(rect.topCenter, rotationHandleCenter, linePaint);

    // Rotation handle circle
    canvas.drawCircle(
      rotationHandleCenter,
      rotationHandleRadius,
      handleFillPaint,
    );
    canvas.drawCircle(
      rotationHandleCenter,
      rotationHandleRadius,
      handleStrokePaint,
    );

    // Draw rotation icon inside (small curved arrow)
    final iconPaint = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;

    final iconPath = Path();
    iconPath.addArc(
      Rect.fromCenter(
        center: rotationHandleCenter,
        width: rotationHandleRadius * 1.2,
        height: rotationHandleRadius * 1.2,
      ),
      -0.5,
      2.5,
    );
    canvas.drawPath(iconPath, iconPaint);

    // Arrow head
    final arrowEnd = Offset(
      rotationHandleCenter.dx + rotationHandleRadius * 0.4,
      rotationHandleCenter.dy - rotationHandleRadius * 0.5,
    );
    canvas.drawLine(
      arrowEnd,
      Offset(arrowEnd.dx + 2, arrowEnd.dy + 2),
      iconPaint,
    );
    canvas.drawLine(
      arrowEnd,
      Offset(arrowEnd.dx - 1, arrowEnd.dy + 2),
      iconPaint,
    );

    // Size indicator (optional - shows dimensions)
    _drawSizeIndicator(canvas, rect, primaryColor);
  }

  void _drawSizeIndicator(Canvas canvas, Rect rect, Color color) {
    final textStyle = TextStyle(
      color: color,
      fontSize: 10,
      fontWeight: FontWeight.w500,
    );

    final sizeText = '${rect.width.round()} × ${rect.height.round()}';
    final textSpan = TextSpan(text: sizeText, style: textStyle);
    final textPainter = TextPainter(
      text: textSpan,
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();

    // Draw background
    final bgRect = Rect.fromCenter(
      center: Offset(rect.center.dx, rect.bottom + 16),
      width: textPainter.width + 8,
      height: textPainter.height + 4,
    );

    final bgPaint = Paint()
      ..color = color.withValues(alpha: 0.9)
      ..style = PaintingStyle.fill;

    canvas.drawRRect(
      RRect.fromRectAndRadius(bgRect, const Radius.circular(3)),
      bgPaint,
    );

    // Draw text
    final whiteTextStyle = TextStyle(
      color: Colors.white,
      fontSize: 10,
      fontWeight: FontWeight.w500,
    );
    final whiteTextSpan = TextSpan(text: sizeText, style: whiteTextStyle);
    final whiteTextPainter = TextPainter(
      text: whiteTextSpan,
      textDirection: TextDirection.ltr,
    );
    whiteTextPainter.layout();
    whiteTextPainter.paint(
      canvas,
      Offset(
        rect.center.dx - whiteTextPainter.width / 2,
        rect.bottom + 16 - whiteTextPainter.height / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant LabelCanvasPainter oldDelegate) {
    return config != oldDelegate.config ||
        elements != oldDelegate.elements ||
        selectedElement != oldDelegate.selectedElement ||
        showGrid != oldDelegate.showGrid ||
        gridSize != oldDelegate.gridSize ||
        zoom != oldDelegate.zoom ||
        alignmentGuides.length != oldDelegate.alignmentGuides.length;
  }
}
