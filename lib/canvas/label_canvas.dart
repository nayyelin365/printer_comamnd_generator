import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../models/models.dart';
import '../providers/canvas_state.dart';
import 'label_canvas_painter.dart';

/// Interactive canvas widget for the label editor
class LabelCanvas extends StatefulWidget {
  final CanvasState canvasState;
  final VoidCallback? onElementSelected;

  const LabelCanvas({
    super.key,
    required this.canvasState,
    this.onElementSelected,
  });

  @override
  State<LabelCanvas> createState() => _LabelCanvasState();
}

class _LabelCanvasState extends State<LabelCanvas> {
  bool _isDragging = false;
  bool _isResizing = false;
  bool _isPanning = false;
  bool _isScaling = false;
  bool _isRotating = false;
  TransformHandle? _activeHandle;
  Offset _lastPosition = Offset.zero;
  // Track accumulated movement for smooth dragging
  double _accumulatedDeltaX = 0;
  double _accumulatedDeltaY = 0;
  // Store original position when drag starts
  int _dragStartX = 0;
  int _dragStartY = 0;
  int _dragStartWidth = 0;
  int _dragStartHeight = 0;
  // For pinch-to-zoom
  double _startZoom = 1.0;
  // For rotation
  double _rotationStartAngle = 0;
  // Alignment guides
  List<AlignmentGuide> _alignmentGuides = [];
  // Key for the canvas container to get correct RenderBox
  final GlobalKey _canvasKey = GlobalKey();
  // Track hovered transform handle for cursor change
  TransformHandle? _hoveredHandle;

  CanvasState get state => widget.canvasState;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            // Set cursor based on hovered handle or current tool
            final cursor = _hoveredHandle != null
                ? _getCursorForHandle(_hoveredHandle!)
                : _getCursorForTool(state.currentTool);

            return ClipRect(
              child: MouseRegion(
                cursor: cursor,
                onHover: _onMouseHover,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: _onTapDown,
                  onScaleStart: _onScaleStart,
                  onScaleUpdate: _onScaleUpdate,
                  onScaleEnd: _onScaleEnd,
                  child: Listener(
                    onPointerSignal: _onPointerSignal,
                    child: Container(
                      color: Colors.grey.shade300,
                      child: Center(
                        child: Transform.translate(
                          offset: state.panOffset,
                          child: Transform.scale(
                            scale: state.zoom,
                            child: Container(
                              key: _canvasKey,
                              width: state.config.widthInDots.toDouble(),
                              height: state.config.heightInDots.toDouble(),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.3),
                                    blurRadius: 10,
                                    offset: const Offset(0, 5),
                                  ),
                                ],
                              ),
                              child: CustomPaint(
                                size: Size(
                                  state.config.widthInDots.toDouble(),
                                  state.config.heightInDots.toDouble(),
                                ),
                                painter: LabelCanvasPainter(
                                  config: state.config,
                                  elements: state.elements,
                                  selectedElement: state.selectedElement,
                                  showGrid: state.showGrid,
                                  gridSize: state.gridSize,
                                  zoom: state.zoom,
                                  alignmentGuides: _alignmentGuides,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  MouseCursor _getCursorForTool(EditorTool tool) {
    switch (tool) {
      case EditorTool.pointer:
        return SystemMouseCursors.basic;
      case EditorTool.text:
      case EditorTool.barcode:
      case EditorTool.qrCode:
      case EditorTool.image:
      case EditorTool.line:
      case EditorTool.rectangle:
        return SystemMouseCursors.precise; // Crosshair for creation tools
    }
  }

  MouseCursor _getCursorForHandle(TransformHandle handle) {
    switch (handle) {
      case TransformHandle.topLeft:
      case TransformHandle.bottomRight:
        return SystemMouseCursors.resizeUpLeftDownRight;
      case TransformHandle.topRight:
      case TransformHandle.bottomLeft:
        return SystemMouseCursors.resizeUpRightDownLeft;
      case TransformHandle.top:
      case TransformHandle.bottom:
        return SystemMouseCursors.resizeUpDown;
      case TransformHandle.left:
      case TransformHandle.right:
        return SystemMouseCursors.resizeLeftRight;
      case TransformHandle.rotation:
        return SystemMouseCursors.grabbing;
    }
  }

  void _onMouseHover(PointerHoverEvent event) {
    if (state.selectedElement == null) {
      if (_hoveredHandle != null) {
        setState(() {
          _hoveredHandle = null;
        });
      }
      return;
    }

    final canvasPosition = _screenToCanvas(event.position);
    final handle = state.hitTestTransformHandle(canvasPosition);

    if (handle != _hoveredHandle) {
      setState(() {
        _hoveredHandle = handle;
      });
    }
  }

  Offset _screenToCanvas(Offset screenPosition) {
    // GlobalKey is now on the actual canvas (white area), so globalToLocal
    // automatically reverses all transforms (Center, Translate, Scale)
    final RenderBox? box =
        _canvasKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return Offset.zero;

    // This gives us the position directly in canvas coordinates!
    final canvasPosition = box.globalToLocal(screenPosition);

    print('_screenToCanvas: screen=$screenPosition -> canvas=$canvasPosition');

    return canvasPosition;
  }

  void _onTapDown(TapDownDetails details) {
    final canvasPosition = _screenToCanvas(details.globalPosition);
    final canvasWidth = state.config.widthInDots.toDouble();
    final canvasHeight = state.config.heightInDots.toDouble();

    print('TapDown: screen=${details.globalPosition}, canvas=$canvasPosition');
    print('  Canvas size: $canvasWidth x $canvasHeight');
    print('  Current tool: ${state.currentTool}');

    // Check if tap is within canvas bounds
    final isWithinCanvas =
        canvasPosition.dx >= 0 &&
        canvasPosition.dx <= canvasWidth &&
        canvasPosition.dy >= 0 &&
        canvasPosition.dy <= canvasHeight;
    print('  isWithinCanvas: $isWithinCanvas');

    // Check for transform handle first (only if we have a selected element)
    if (state.selectedElement != null) {
      final handle = state.hitTestTransformHandle(canvasPosition);
      if (handle != null) {
        print('  Hit transform handle: $handle');
        return; // Will be handled by scale gestures
      }
    }

    // Hit test for element
    final element = state.hitTest(canvasPosition);

    if (element != null) {
      // Clicked on existing element - select it
      print('  -> Selecting element ${element.id}');
      state.selectElement(element);
      _alignmentGuides = [];
      widget.onElementSelected?.call();
    } else if (isWithinCanvas && state.currentTool != EditorTool.pointer) {
      // Clicked on empty canvas with a creation tool - create element at position
      print('  -> Creating element with tool ${state.currentTool}');
      final created = state.createElementAtPosition(
        canvasPosition.dx.round(),
        canvasPosition.dy.round(),
      );
      print('  -> Created: $created');
      if (created) {
        widget.onElementSelected?.call();
      }
    } else {
      // Clicked on empty space with pointer tool - deselect
      print('  -> Deselecting (pointer tool or outside canvas)');
      state.selectElement(null);
      _alignmentGuides = [];
      widget.onElementSelected?.call();
    }
  }

  void _onScaleStart(ScaleStartDetails details) {
    _startZoom = state.zoom;

    // Check if this is a multi-touch gesture (pinch)
    if (details.pointerCount > 1) {
      _isScaling = true;
      return;
    }

    final canvasPosition = _screenToCanvas(details.focalPoint);
    _lastPosition = canvasPosition;

    // Debug: Log scale start position
    print('ScaleStart: screen=${details.focalPoint}, canvas=$canvasPosition');
    print('  Selected element: ${state.selectedElement?.id}');

    // Check if we're starting on a transform handle
    final handle = state.hitTestTransformHandle(canvasPosition);
    if (handle != null) {
      print('  Hit transform handle: $handle');
      _activeHandle = handle;

      if (handle == TransformHandle.rotation) {
        _isRotating = true;
        // Calculate initial angle from element center to mouse
        if (state.selectedElement != null) {
          final element = state.selectedElement!;
          final center = Offset(
            element.x + element.width / 2,
            element.y + element.height / 2,
          );
          _rotationStartAngle = (canvasPosition - center).direction;
        }
      } else {
        _isResizing = true;
        if (state.selectedElement != null) {
          _dragStartX = state.selectedElement!.x;
          _dragStartY = state.selectedElement!.y;
          _dragStartWidth = state.selectedElement!.width;
          _dragStartHeight = state.selectedElement!.height;
        }
      }
      return;
    }

    // Check if we're starting on an element
    final element = state.hitTest(canvasPosition);
    print('  Hit test result: ${element?.id}');
    if (element != null) {
      print('  -> DRAGGING element ${element.id}');
      state.selectElement(element);
      _isDragging = true;
      // Reset accumulated delta and store start position
      _accumulatedDeltaX = 0;
      _accumulatedDeltaY = 0;
      _dragStartX = element.x;
      _dragStartY = element.y;
    } else {
      // Start panning (deselect element when clicking empty space)
      print('  -> PANNING (no element hit)');
      if (state.selectedElement != null) {
        state.selectElement(null);
        widget.onElementSelected?.call();
      }
      _hoveredHandle = null;
      _isPanning = true;
      _lastPosition = details.localFocalPoint;
    }
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    // Handle pinch-to-zoom
    if (_isScaling || details.pointerCount > 1) {
      _isScaling = true;
      final newZoom = _startZoom * details.scale;
      state.setZoom(newZoom);
      return;
    }

    if (_isPanning) {
      state.pan(details.focalPointDelta);
      return;
    }

    final canvasPosition = _screenToCanvas(details.focalPoint);
    final delta = canvasPosition - _lastPosition;

    if (_isRotating && state.selectedElement != null) {
      _handleRotation(canvasPosition);
    } else if (_isResizing && state.selectedElement != null) {
      _handleTransformResize(canvasPosition);
    } else if (_isDragging && state.selectedElement != null) {
      // Accumulate delta for smooth movement
      _accumulatedDeltaX += delta.dx;
      _accumulatedDeltaY += delta.dy;

      // Calculate new position from start position + accumulated delta
      state.setElementPositionSmooth(
        state.selectedElement!,
        _dragStartX + _accumulatedDeltaX.round(),
        _dragStartY + _accumulatedDeltaY.round(),
      );

      // Update alignment guides
      setState(() {
        _alignmentGuides = state.getAlignmentGuides(state.selectedElement!);
      });
    }

    _lastPosition = canvasPosition;
  }

  void _onScaleEnd(ScaleEndDetails details) {
    // Snap to grid when drag ends if enabled
    if (_isDragging && state.selectedElement != null) {
      state.snapElementToGrid(state.selectedElement!);
    }

    // Clear alignment guides
    setState(() {
      _alignmentGuides = [];
    });

    _isDragging = false;
    _isResizing = false;
    _isPanning = false;
    _isScaling = false;
    _isRotating = false;
    _activeHandle = null;
    _hoveredHandle = null;
  }

  void _handleRotation(Offset canvasPosition) {
    if (state.selectedElement == null) return;

    final element = state.selectedElement!;
    final center = Offset(
      element.x + element.width / 2,
      element.y + element.height / 2,
    );

    // Calculate angle from element center to current mouse position
    final currentAngle = (canvasPosition - center).direction;
    final angleDelta = (currentAngle - _rotationStartAngle) * 180 / 3.14159;

    // Snap to 90-degree increments
    final snappedAngle =
        ((element.rotation.degrees + angleDelta.round()) / 90).round() * 90;
    final normalizedAngle = ((snappedAngle % 360) + 360) % 360;

    state.setElementRotation(
      element,
      ElementRotation.fromDegrees(normalizedAngle),
    );
    _rotationStartAngle = currentAngle;
  }

  void _handleTransformResize(Offset canvasPosition) {
    if (state.selectedElement == null || _activeHandle == null) return;

    final element = state.selectedElement!;
    int newWidth = _dragStartWidth;
    int newHeight = _dragStartHeight;
    int newX = _dragStartX;
    int newY = _dragStartY;

    switch (_activeHandle!) {
      case TransformHandle.topLeft:
        newX = canvasPosition.dx.round();
        newY = canvasPosition.dy.round();
        newWidth = _dragStartX + _dragStartWidth - newX;
        newHeight = _dragStartY + _dragStartHeight - newY;
        break;
      case TransformHandle.topRight:
        newY = canvasPosition.dy.round();
        newWidth = (canvasPosition.dx - _dragStartX).round();
        newHeight = _dragStartY + _dragStartHeight - newY;
        break;
      case TransformHandle.bottomLeft:
        newX = canvasPosition.dx.round();
        newWidth = _dragStartX + _dragStartWidth - newX;
        newHeight = (canvasPosition.dy - _dragStartY).round();
        break;
      case TransformHandle.bottomRight:
        newWidth = (canvasPosition.dx - _dragStartX).round();
        newHeight = (canvasPosition.dy - _dragStartY).round();
        break;
      case TransformHandle.top:
        newY = canvasPosition.dy.round();
        newHeight = _dragStartY + _dragStartHeight - newY;
        break;
      case TransformHandle.bottom:
        newHeight = (canvasPosition.dy - _dragStartY).round();
        break;
      case TransformHandle.left:
        newX = canvasPosition.dx.round();
        newWidth = _dragStartX + _dragStartWidth - newX;
        break;
      case TransformHandle.right:
        newWidth = (canvasPosition.dx - _dragStartX).round();
        break;
      case TransformHandle.rotation:
        // Handled by _handleRotation
        return;
    }

    // Apply constraints using the smooth resize method
    const minSize = 10;
    if (newWidth >= minSize && newHeight >= minSize) {
      state.resizeElementSmooth(element, newX, newY, newWidth, newHeight);
    }
  }

  void _onPointerSignal(PointerSignalEvent event) {
    if (event is PointerScrollEvent) {
      // Zoom with scroll wheel
      if (event.scrollDelta.dy < 0) {
        state.zoomIn();
      } else {
        state.zoomOut();
      }
    }
  }
}
