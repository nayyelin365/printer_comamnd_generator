import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/services.dart';

/// Tool types for Figma-like behavior
enum EditorTool {
  pointer, // Select and move elements
  text, // Create text elements
  barcode, // Create barcode elements
  qrCode, // Create QR code elements
  image, // Create image elements
  line, // Create line elements
  rectangle, // Create rectangle elements
}

/// State management for the label editor canvas
class CanvasState extends ChangeNotifier {
  LabelConfig _config;
  List<LabelElement> _elements = [];
  LabelElement? _selectedElement;

  // Current tool (Figma-like)
  EditorTool _currentTool = EditorTool.pointer;

  // History for undo/redo
  final List<List<LabelElement>> _undoStack = [];
  final List<List<LabelElement>> _redoStack = [];
  static const int _maxHistorySize = 50;

  // Canvas view state
  double _zoom = 1.0;
  Offset _panOffset = Offset.zero;
  bool _showGrid = true;
  bool _snapToGrid = true;
  int _gridSize = 20; // Grid size in dots

  // Services
  final ZPLGeneratorService _zplService = ZPLGeneratorService();

  CanvasState({required LabelConfig config}) : _config = config;

  // Getters
  LabelConfig get config => _config;
  List<LabelElement> get elements => List.unmodifiable(_elements);
  LabelElement? get selectedElement => _selectedElement;
  EditorTool get currentTool => _currentTool;
  double get zoom => _zoom;
  Offset get panOffset => _panOffset;
  bool get showGrid => _showGrid;
  bool get snapToGrid => _snapToGrid;
  int get gridSize => _gridSize;
  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;

  // Set current tool (Figma-like)
  void setTool(EditorTool tool) {
    _currentTool = tool;
    notifyListeners();
  }

  // Update config
  void updateConfig(LabelConfig newConfig) {
    _config = newConfig;
    notifyListeners();
  }

  // Save current state for undo
  void _saveState() {
    _undoStack.add(_elements.map((e) => e.copyWith()).toList());
    if (_undoStack.length > _maxHistorySize) {
      _undoStack.removeAt(0);
    }
    _redoStack.clear();
  }

  // Undo last action
  void undo() {
    if (_undoStack.isEmpty) return;

    _redoStack.add(_elements.map((e) => e.copyWith()).toList());
    _elements = _undoStack.removeLast();
    _selectedElement = null;
    notifyListeners();
  }

  // Redo last undone action
  void redo() {
    if (_redoStack.isEmpty) return;

    _undoStack.add(_elements.map((e) => e.copyWith()).toList());
    _elements = _redoStack.removeLast();
    _selectedElement = null;
    notifyListeners();
  }

  // Add element
  void addElement(LabelElement element) {
    _saveState();
    element.layerOrder = _elements.length;
    _elements.add(element);
    selectElement(element);
    notifyListeners();
  }

  /// Create element at position based on current tool (Figma-style)
  /// Returns true if an element was created, false otherwise
  bool createElementAtPosition(int x, int y) {
    if (_currentTool == EditorTool.pointer) return false;

    final id = DateTime.now().millisecondsSinceEpoch.toString();
    LabelElement? element;

    switch (_currentTool) {
      case EditorTool.text:
        element = TextElement(
          id: id,
          x: x,
          y: y,
          content: 'Text',
          fontSize: 30,
        );
        break;
      case EditorTool.barcode:
        element = BarcodeElement(id: id, x: x, y: y, data: '123456789');
        break;
      case EditorTool.qrCode:
        element = QRCodeElement(id: id, x: x, y: y, data: 'QR Data');
        break;
      case EditorTool.image:
        element = ImageElement(id: id, x: x, y: y);
        break;
      case EditorTool.line:
        element = LineElement(id: id, x: x, y: y);
        break;
      case EditorTool.rectangle:
        element = RectangleElement(id: id, x: x, y: y);
        break;
      case EditorTool.pointer:
        return false;
    }

    addElement(element);
    // Switch back to pointer tool after creating element (like Figma)
    _currentTool = EditorTool.pointer;
    notifyListeners();
    return true;
  }

  // Remove element
  void removeElement(LabelElement element) {
    _saveState();
    _elements.remove(element);
    if (_selectedElement == element) {
      _selectedElement = null;
    }
    _reorderLayers();
    notifyListeners();
  }

  // Remove selected element
  void removeSelectedElement() {
    if (_selectedElement != null) {
      removeElement(_selectedElement!);
    }
  }

  // Select element
  void selectElement(LabelElement? element) {
    // Deselect previous
    if (_selectedElement != null) {
      _selectedElement!.isSelected = false;
    }

    _selectedElement = element;

    if (element != null) {
      element.isSelected = true;
    }

    notifyListeners();
  }

  // Deselect all
  void deselectAll() {
    for (final element in _elements) {
      element.isSelected = false;
    }
    _selectedElement = null;
    notifyListeners();
  }

  // Update element
  void updateElement(LabelElement element) {
    final index = _elements.indexWhere((e) => e.id == element.id);
    if (index != -1) {
      _elements[index] = element;
      if (_selectedElement?.id == element.id) {
        _selectedElement = element;
      }
      notifyListeners();
    }
  }

  // Move element with optional snap to grid
  void moveElement(LabelElement element, int deltaX, int deltaY) {
    int newX = element.x + deltaX;
    int newY = element.y + deltaY;

    if (_snapToGrid) {
      newX = ((newX / _gridSize).round() * _gridSize);
      newY = ((newY / _gridSize).round() * _gridSize);
    }

    // Constrain to canvas
    newX = newX.clamp(0, _config.widthInDots - element.width);
    newY = newY.clamp(0, _config.heightInDots - element.height);

    element.x = newX;
    element.y = newY;
    notifyListeners();
  }

  // Set element position smoothly during drag (no snap, applied at end)
  void setElementPositionSmooth(LabelElement element, int x, int y) {
    // Constrain to canvas without snapping during drag
    final newX = x.clamp(0, _config.widthInDots - element.width);
    final newY = y.clamp(0, _config.heightInDots - element.height);

    element.x = newX;
    element.y = newY;
    notifyListeners();
  }

  // Snap element to grid (call after drag ends)
  void snapElementToGrid(LabelElement element) {
    if (!_snapToGrid) return;

    element.x = ((element.x / _gridSize).round() * _gridSize).clamp(
      0,
      _config.widthInDots - element.width,
    );
    element.y = ((element.y / _gridSize).round() * _gridSize).clamp(
      0,
      _config.heightInDots - element.height,
    );
    notifyListeners();
  }

  // Set element position directly
  void setElementPosition(LabelElement element, int x, int y) {
    _saveState();

    int newX = x;
    int newY = y;

    if (_snapToGrid) {
      newX = ((newX / _gridSize).round() * _gridSize);
      newY = ((newY / _gridSize).round() * _gridSize);
    }

    newX = newX.clamp(0, _config.widthInDots - element.width);
    newY = newY.clamp(0, _config.heightInDots - element.height);

    element.x = newX;
    element.y = newY;
    notifyListeners();
  }

  // Resize element smoothly during drag (no state save)
  void resizeElementSmooth(
    LabelElement element,
    int newX,
    int newY,
    int newWidth,
    int newHeight,
  ) {
    const minSize = 10;
    element.x = newX.clamp(0, _config.widthInDots - minSize);
    element.y = newY.clamp(0, _config.heightInDots - minSize);
    element.width = newWidth.clamp(minSize, _config.widthInDots - element.x);
    element.height = newHeight.clamp(minSize, _config.heightInDots - element.y);
    notifyListeners();
  }

  // Resize element
  void resizeElement(LabelElement element, int newWidth, int newHeight) {
    _saveState();

    if (_snapToGrid) {
      newWidth = ((newWidth / _gridSize).round() * _gridSize).clamp(
        _gridSize,
        _config.widthInDots,
      );
      newHeight = ((newHeight / _gridSize).round() * _gridSize).clamp(
        _gridSize,
        _config.heightInDots,
      );
    }

    element.width = newWidth.clamp(10, _config.widthInDots - element.x);
    element.height = newHeight.clamp(10, _config.heightInDots - element.y);
    notifyListeners();
  }

  // Layer ordering
  void bringToFront(LabelElement element) {
    _saveState();
    final maxOrder = _elements.fold<int>(
      0,
      (max, e) => e.layerOrder > max ? e.layerOrder : max,
    );
    element.layerOrder = maxOrder + 1;
    notifyListeners();
  }

  void sendToBack(LabelElement element) {
    _saveState();
    final minOrder = _elements.fold<int>(
      0,
      (min, e) => e.layerOrder < min ? e.layerOrder : min,
    );
    element.layerOrder = minOrder - 1;
    _reorderLayers();
    notifyListeners();
  }

  void bringForward(LabelElement element) {
    _saveState();
    final sorted = List<LabelElement>.from(_elements)
      ..sort((a, b) => a.layerOrder.compareTo(b.layerOrder));
    final index = sorted.indexOf(element);
    if (index < sorted.length - 1) {
      final other = sorted[index + 1];
      final temp = element.layerOrder;
      element.layerOrder = other.layerOrder;
      other.layerOrder = temp;
    }
    notifyListeners();
  }

  void sendBackward(LabelElement element) {
    _saveState();
    final sorted = List<LabelElement>.from(_elements)
      ..sort((a, b) => a.layerOrder.compareTo(b.layerOrder));
    final index = sorted.indexOf(element);
    if (index > 0) {
      final other = sorted[index - 1];
      final temp = element.layerOrder;
      element.layerOrder = other.layerOrder;
      other.layerOrder = temp;
    }
    notifyListeners();
  }

  void _reorderLayers() {
    final sorted = List<LabelElement>.from(_elements)
      ..sort((a, b) => a.layerOrder.compareTo(b.layerOrder));
    for (int i = 0; i < sorted.length; i++) {
      sorted[i].layerOrder = i;
    }
  }

  // Zoom
  void setZoom(double newZoom) {
    _zoom = newZoom.clamp(0.1, 5.0);
    notifyListeners();
  }

  void zoomIn() {
    setZoom(_zoom * 1.2);
  }

  void zoomOut() {
    setZoom(_zoom / 1.2);
  }

  void resetZoom() {
    _zoom = 1.0;
    _panOffset = Offset.zero;
    notifyListeners();
  }

  // Pan
  void setPanOffset(Offset offset) {
    _panOffset = offset;
    notifyListeners();
  }

  void pan(Offset delta) {
    _panOffset += delta;
    notifyListeners();
  }

  // Grid
  void toggleGrid() {
    _showGrid = !_showGrid;
    notifyListeners();
  }

  void toggleSnapToGrid() {
    _snapToGrid = !_snapToGrid;
    notifyListeners();
  }

  void setGridSize(int size) {
    _gridSize = size.clamp(5, 100);
    notifyListeners();
  }

  // Duplicate selected element
  void duplicateSelected() {
    if (_selectedElement == null) return;

    _saveState();

    final copy = _selectedElement!.copyWith();
    // Update the copy's properties for the duplicate
    copy.x += _gridSize;
    copy.y += _gridSize;
    copy.layerOrder = _elements.length;
    copy.isSelected = false;

    // Create a new element with a new ID based on the type
    final newElement = _createDuplicateWithNewId(copy);

    _elements.add(newElement);
    selectElement(newElement);
    notifyListeners();
  }

  // Helper to create a duplicate with a new ID
  LabelElement _createDuplicateWithNewId(LabelElement element) {
    final newId = DateTime.now().millisecondsSinceEpoch.toString();
    switch (element.type) {
      case ElementType.text:
        return (element as TextElement).copyWith(id: newId);
      case ElementType.barcode:
        return (element as BarcodeElement).copyWith(id: newId);
      case ElementType.qrCode:
        return (element as QRCodeElement).copyWith(id: newId);
      case ElementType.image:
        return (element as ImageElement).copyWith(id: newId);
      case ElementType.line:
        return (element as LineElement).copyWith(id: newId);
      case ElementType.rectangle:
        return (element as RectangleElement).copyWith(id: newId);
    }
  }

  // Generate ZPL
  String generateZPL() {
    return _zplService.generateZPL(config: _config, elements: _elements);
  }

  // Hit testing - find element at position
  LabelElement? hitTest(Offset position, {double tolerance = 10.0}) {
    print('hitTest at $position, ${_elements.length} elements');

    // Test in reverse order (top elements first)
    final sorted = List<LabelElement>.from(_elements)
      ..sort((a, b) => b.layerOrder.compareTo(a.layerOrder));

    for (final element in sorted) {
      if (!element.isLocked) {
        // Add tolerance to make elements easier to click
        final rect = Rect.fromLTWH(
          element.x.toDouble() - tolerance,
          element.y.toDouble() - tolerance,
          element.width.toDouble() + tolerance * 2,
          element.height.toDouble() + tolerance * 2,
        );
        final contains = rect.contains(position);
        print(
          '  ${element.id}: rect=$rect (with tolerance), contains=$contains',
        );
        if (contains) {
          return element;
        }
      }
    }
    return null;
  }

  // Check if position is on any transform handle
  TransformHandle? hitTestTransformHandle(Offset position) {
    if (_selectedElement == null) return null;

    final element = _selectedElement!;
    const handleSize = 12.0;
    const sideHandleLength = 16.0;

    // Check rotation handle first (above the element)
    final rotationHandleCenter = Offset(
      element.x + element.width / 2,
      element.y - 30.0,
    );
    if ((position - rotationHandleCenter).distance <= handleSize / 2 + 4) {
      return TransformHandle.rotation;
    }

    // Corner handles
    final corners = {
      TransformHandle.topLeft: Offset(
        element.x.toDouble(),
        element.y.toDouble(),
      ),
      TransformHandle.topRight: Offset(
        (element.x + element.width).toDouble(),
        element.y.toDouble(),
      ),
      TransformHandle.bottomLeft: Offset(
        element.x.toDouble(),
        (element.y + element.height).toDouble(),
      ),
      TransformHandle.bottomRight: Offset(
        (element.x + element.width).toDouble(),
        (element.y + element.height).toDouble(),
      ),
    };

    for (final entry in corners.entries) {
      final handleRect = Rect.fromCenter(
        center: entry.value,
        width: handleSize,
        height: handleSize,
      );
      if (handleRect.contains(position)) {
        return entry.key;
      }
    }

    // Side handles
    final sides = {
      TransformHandle.top: Rect.fromCenter(
        center: Offset(element.x + element.width / 2, element.y.toDouble()),
        width: sideHandleLength,
        height: handleSize,
      ),
      TransformHandle.bottom: Rect.fromCenter(
        center: Offset(
          element.x + element.width / 2,
          (element.y + element.height).toDouble(),
        ),
        width: sideHandleLength,
        height: handleSize,
      ),
      TransformHandle.left: Rect.fromCenter(
        center: Offset(element.x.toDouble(), element.y + element.height / 2),
        width: handleSize,
        height: sideHandleLength,
      ),
      TransformHandle.right: Rect.fromCenter(
        center: Offset(
          (element.x + element.width).toDouble(),
          element.y + element.height / 2,
        ),
        width: handleSize,
        height: sideHandleLength,
      ),
    };

    for (final entry in sides.entries) {
      if (entry.value.contains(position)) {
        return entry.key;
      }
    }

    return null;
  }

  // Check if position is on resize handle (legacy - now uses transform handles)
  ResizeHandle? hitTestResizeHandle(Offset position) {
    final handle = hitTestTransformHandle(position);
    if (handle == null) return null;

    switch (handle) {
      case TransformHandle.topLeft:
        return ResizeHandle.topLeft;
      case TransformHandle.topRight:
        return ResizeHandle.topRight;
      case TransformHandle.bottomLeft:
        return ResizeHandle.bottomLeft;
      case TransformHandle.bottomRight:
        return ResizeHandle.bottomRight;
      default:
        return null;
    }
  }

  // Clear all elements
  void clearAll() {
    _saveState();
    _elements.clear();
    _selectedElement = null;
    notifyListeners();
  }

  // Load project
  void loadProject(LabelProject project) {
    _config = project.config;
    _elements = project.elements;
    _selectedElement = null;
    _undoStack.clear();
    _redoStack.clear();
    notifyListeners();
  }

  // Create project
  LabelProject createProject(String name) {
    return LabelProject(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      createdAt: DateTime.now(),
      modifiedAt: DateTime.now(),
      config: _config,
      elements: _elements.map((e) => e.copyWith()).toList(),
    );
  }

  // Alignment guides
  List<AlignmentGuide> getAlignmentGuides(LabelElement movingElement) {
    final guides = <AlignmentGuide>[];
    final canvasCenterX = _config.widthInDots / 2;
    final canvasCenterY = _config.heightInDots / 2;

    final movingCenterX = movingElement.x + movingElement.width / 2;
    final movingCenterY = movingElement.y + movingElement.height / 2;

    // Canvas center guides
    if ((movingCenterX - canvasCenterX).abs() < 10) {
      guides.add(
        AlignmentGuide(
          type: AlignmentGuideType.vertical,
          position: canvasCenterX,
          start: 0,
          end: _config.heightInDots.toDouble(),
        ),
      );
    }
    if ((movingCenterY - canvasCenterY).abs() < 10) {
      guides.add(
        AlignmentGuide(
          type: AlignmentGuideType.horizontal,
          position: canvasCenterY,
          start: 0,
          end: _config.widthInDots.toDouble(),
        ),
      );
    }

    // Element edge guides
    for (final element in _elements) {
      if (element.id == movingElement.id) continue;

      // Vertical alignments (left, center, right)
      if ((movingElement.x - element.x).abs() < 5) {
        guides.add(
          AlignmentGuide(
            type: AlignmentGuideType.vertical,
            position: element.x.toDouble(),
            start: 0,
            end: _config.heightInDots.toDouble(),
          ),
        );
      }
      if ((movingElement.x + movingElement.width - element.x - element.width)
              .abs() <
          5) {
        guides.add(
          AlignmentGuide(
            type: AlignmentGuideType.vertical,
            position: (element.x + element.width).toDouble(),
            start: 0,
            end: _config.heightInDots.toDouble(),
          ),
        );
      }

      // Horizontal alignments (top, center, bottom)
      if ((movingElement.y - element.y).abs() < 5) {
        guides.add(
          AlignmentGuide(
            type: AlignmentGuideType.horizontal,
            position: element.y.toDouble(),
            start: 0,
            end: _config.widthInDots.toDouble(),
          ),
        );
      }
      if ((movingElement.y + movingElement.height - element.y - element.height)
              .abs() <
          5) {
        guides.add(
          AlignmentGuide(
            type: AlignmentGuideType.horizontal,
            position: (element.y + element.height).toDouble(),
            start: 0,
            end: _config.widthInDots.toDouble(),
          ),
        );
      }
    }

    return guides;
  }

  // Check for rotation handle
  bool hitTestRotationHandle(Offset position) {
    if (_selectedElement == null) return false;

    final element = _selectedElement!;
    final rotationHandleY = element.y - 30.0;
    final rotationHandleX = element.x + element.width / 2;

    const handleRadius = 10.0;
    final distance =
        (position - Offset(rotationHandleX, rotationHandleY)).distance;
    return distance <= handleRadius;
  }

  // Rotate element
  void rotateElementBy(LabelElement element, double angleDelta) {
    // For now, snap to 90-degree increments
    final currentDegrees = element.rotation.degrees;
    final newDegrees =
        ((currentDegrees + angleDelta.round()) % 360 + 360) % 360;

    // Snap to nearest 90 degrees
    final snappedDegrees = ((newDegrees / 90).round() * 90) % 360;
    element.rotation = ElementRotation.fromDegrees(snappedDegrees);
    notifyListeners();
  }

  void setElementRotation(LabelElement element, ElementRotation rotation) {
    element.rotation = rotation;
    notifyListeners();
  }
}

/// Transform handle types
enum TransformHandle {
  // Corner resize handles
  topLeft,
  topRight,
  bottomLeft,
  bottomRight,
  // Side resize handles
  top,
  right,
  bottom,
  left,
  // Rotation handle
  rotation,
}

// Keep old enum for compatibility
enum ResizeHandle { topLeft, topRight, bottomLeft, bottomRight }

/// Alignment guide for snapping
class AlignmentGuide {
  final AlignmentGuideType type;
  final double position;
  final double start;
  final double end;

  AlignmentGuide({
    required this.type,
    required this.position,
    required this.start,
    required this.end,
  });
}

enum AlignmentGuideType { horizontal, vertical }
