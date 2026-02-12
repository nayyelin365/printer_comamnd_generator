import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../canvas/label_canvas.dart';
import '../models/models.dart';
import '../providers/canvas_state.dart';
import '../services/services.dart';
import '../widgets/property_panels.dart';
import '../widgets/toolbar.dart';
import 'zpl_preview_screen.dart';

/// Main label editor screen with canvas and property panels
class LabelEditorScreen extends StatefulWidget {
  final LabelConfig config;
  final LabelProject? project;

  const LabelEditorScreen({super.key, required this.config, this.project});

  @override
  State<LabelEditorScreen> createState() => _LabelEditorScreenState();
}

class _LabelEditorScreenState extends State<LabelEditorScreen> {
  late CanvasState _canvasState;
  final FileService _fileService = FileService();
  final FocusNode _focusNode = FocusNode();
  bool _showPropertyPanel = true;
  bool _showLayerPanel = false;

  @override
  void initState() {
    super.initState();
    _canvasState = CanvasState(config: widget.config);

    if (widget.project != null) {
      _canvasState.loadProject(widget.project!);
    }
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _canvasState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.label_outline),
              const SizedBox(width: 8),
              Text(
                '${widget.config.widthInDots} x ${widget.config.heightInDots} dots',
                style: const TextStyle(fontSize: 16),
              ),
            ],
          ),
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
          actions: [
            // Toggle property panel
            IconButton(
              icon: Icon(
                _showPropertyPanel
                    ? Icons.view_sidebar
                    : Icons.view_sidebar_outlined,
              ),
              tooltip: 'Toggle Property Panel',
              onPressed: () {
                setState(() => _showPropertyPanel = !_showPropertyPanel);
              },
            ),
            // Toggle layers panel
            IconButton(
              icon: Icon(
                _showLayerPanel ? Icons.layers : Icons.layers_outlined,
              ),
              tooltip: 'Toggle Layers Panel',
              onPressed: () {
                setState(() => _showLayerPanel = !_showLayerPanel);
              },
            ),
            const VerticalDivider(),
            // File operations
            PopupMenuButton<String>(
              icon: const Icon(Icons.save),
              tooltip: 'Save/Export',
              onSelected: _handleMenuAction,
              itemBuilder: (context) => [
                const PopupMenuItem(value: 'save', child: Text('Save Project')),
                const PopupMenuItem(value: 'load', child: Text('Load Project')),
                const PopupMenuDivider(),
                const PopupMenuItem(
                  value: 'export_zpl',
                  child: Text('Export ZPL'),
                ),
                const PopupMenuItem(
                  value: 'copy_zpl',
                  child: Text('Copy ZPL to Clipboard'),
                ),
                const PopupMenuItem(
                  value: 'preview',
                  child: Text('Preview ZPL'),
                ),
              ],
            ),
          ],
        ),
        body: ListenableBuilder(
          listenable: _canvasState,
          builder: (context, _) {
            return Column(
              children: [
                // Top toolbar (Figma-style tool selection)
                EditorToolbar(canvasState: _canvasState),
                const Divider(height: 1),
                // Main content area
                Expanded(
                  child: Row(
                    children: [
                      // Layers panel (left)
                      if (_showLayerPanel) ...[
                        _buildLayersPanel(),
                        const VerticalDivider(width: 1),
                      ],
                      // Canvas (center)
                      Expanded(
                        child: Column(
                          children: [
                            // Position indicator
                            _buildPositionIndicator(),
                            // Canvas
                            Expanded(
                              child: LabelCanvas(
                                canvasState: _canvasState,
                                onElementSelected: () => setState(() {}),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Property panel (right)
                      if (_showPropertyPanel) ...[
                        const VerticalDivider(width: 1),
                        _buildPropertyPanel(),
                      ],
                    ],
                  ),
                ),
                // Bottom status bar
                _buildStatusBar(),
              ],
            );
          },
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _showZPLPreview,
          icon: const Icon(Icons.code),
          label: const Text('Generate ZPL'),
        ),
      ),
    );
  }

  void _handleKeyEvent(KeyEvent event) {
    if (event is KeyDownEvent) {
      // Tool shortcuts (like Figma)
      switch (event.logicalKey) {
        case LogicalKeyboardKey.keyV:
          _canvasState.setTool(EditorTool.pointer);
          return;
        case LogicalKeyboardKey.keyT:
          _canvasState.setTool(EditorTool.text);
          return;
        case LogicalKeyboardKey.keyB:
          _canvasState.setTool(EditorTool.barcode);
          return;
        case LogicalKeyboardKey.keyQ:
          _canvasState.setTool(EditorTool.qrCode);
          return;
        case LogicalKeyboardKey.keyI:
          _canvasState.setTool(EditorTool.image);
          return;
        case LogicalKeyboardKey.keyL:
          _canvasState.setTool(EditorTool.line);
          return;
        case LogicalKeyboardKey.keyR:
          _canvasState.setTool(EditorTool.rectangle);
          return;
        case LogicalKeyboardKey.escape:
          // Escape to deselect and switch to pointer
          _canvasState.selectElement(null);
          _canvasState.setTool(EditorTool.pointer);
          return;
        default:
          break;
      }

      // Delete selected element with Delete or Backspace key
      // But only if no text field has focus
      if (event.logicalKey == LogicalKeyboardKey.delete ||
          event.logicalKey == LogicalKeyboardKey.backspace) {
        // Check if a text field currently has focus
        final primaryFocus = FocusManager.instance.primaryFocus;
        final isTextFieldFocused = primaryFocus?.context != null;

        // Only handle delete if no text field is focused
        if (!isTextFieldFocused && _canvasState.selectedElement != null) {
          final elementName = _canvasState.selectedElement!.displayName;
          _canvasState.removeSelectedElement();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Deleted: $elementName'),
              duration: const Duration(seconds: 1),
            ),
          );
          setState(() {});
        }
      }
    }
  }

  Widget _buildPositionIndicator() {
    final selected = _canvasState.selectedElement;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Colors.grey.shade100,
      child: Row(
        children: [
          if (selected != null) ...[
            _buildPositionChip('X', selected.x),
            const SizedBox(width: 8),
            _buildPositionChip('Y', selected.y),
            const SizedBox(width: 16),
            _buildPositionChip('W', selected.width),
            const SizedBox(width: 8),
            _buildPositionChip('H', selected.height),
          ] else
            Text(
              'No element selected',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          const Spacer(),
          // Zoom controls
          IconButton(
            icon: const Icon(Icons.zoom_out, size: 20),
            onPressed: _canvasState.zoomOut,
            tooltip: 'Zoom Out',
          ),
          Text('${(_canvasState.zoom * 100).round()}%'),
          IconButton(
            icon: const Icon(Icons.zoom_in, size: 20),
            onPressed: _canvasState.zoomIn,
            tooltip: 'Zoom In',
          ),
          IconButton(
            icon: const Icon(Icons.fit_screen, size: 20),
            onPressed: _canvasState.resetZoom,
            tooltip: 'Reset Zoom',
          ),
        ],
      ),
    );
  }

  Widget _buildPositionChip(String label, int value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.deepPurple.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        '$label: $value',
        style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
      ),
    );
  }

  Widget _buildPropertyPanel() {
    return Container(
      width: 320,
      color: Colors.grey.shade50,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.grey.shade200,
            child: const Text(
              'Properties',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: _canvasState.selectedElement != null
                  ? PropertyPanel(
                      element: _canvasState.selectedElement!,
                      onUpdate: (element) {
                        _canvasState.updateElement(element);
                      },
                      onDelete: () {
                        _canvasState.removeSelectedElement();
                      },
                    )
                  : _buildNoSelectionPanel(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoSelectionPanel() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.touch_app, size: 48, color: Colors.grey.shade400),
        const SizedBox(height: 16),
        Text(
          'Select an element to edit its properties',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey.shade600),
        ),
        const SizedBox(height: 24),
        const Text(
          'Or add a new element from the toolbar above',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: Colors.grey),
        ),
      ],
    );
  }

  Widget _buildLayersPanel() {
    final elements = List<LabelElement>.from(_canvasState.elements)
      ..sort((a, b) => b.layerOrder.compareTo(a.layerOrder));

    return Container(
      width: 220,
      color: Colors.grey.shade50,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.grey.shade200,
            child: const Text(
              'Layers',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: elements.isEmpty
                ? Center(
                    child: Text(
                      'No elements',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  )
                : ReorderableListView.builder(
                    itemCount: elements.length,
                    onReorder: (oldIndex, newIndex) {
                      // Handle reordering
                      if (newIndex > oldIndex) newIndex--;
                      final element = elements[oldIndex];
                      if (newIndex < oldIndex) {
                        _canvasState.bringForward(element);
                      } else {
                        _canvasState.sendBackward(element);
                      }
                    },
                    itemBuilder: (context, index) {
                      final element = elements[index];
                      final isSelected = element.isSelected;
                      return ListTile(
                        key: ValueKey(element.id),
                        leading: _getElementIcon(element.type),
                        title: Text(
                          element.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13),
                        ),
                        selected: isSelected,
                        selectedTileColor: Colors.deepPurple.withValues(
                          alpha: 0.1,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(
                                element.isLocked ? Icons.lock : Icons.lock_open,
                                size: 18,
                              ),
                              onPressed: () {
                                element.isLocked = !element.isLocked;
                                _canvasState.updateElement(element);
                              },
                            ),
                          ],
                        ),
                        onTap: () {
                          _canvasState.selectElement(element);
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _getElementIcon(ElementType type) {
    switch (type) {
      case ElementType.text:
        return const Icon(Icons.text_fields, size: 20);
      case ElementType.barcode:
        return const Icon(Icons.view_week, size: 20);
      case ElementType.qrCode:
        return const Icon(Icons.qr_code, size: 20);
      case ElementType.image:
        return const Icon(Icons.image, size: 20);
      case ElementType.line:
        return const Icon(Icons.horizontal_rule, size: 20);
      case ElementType.rectangle:
        return const Icon(Icons.rectangle_outlined, size: 20);
    }
  }

  Widget _buildStatusBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Colors.grey.shade200,
      child: Row(
        children: [
          Text(
            'Elements: ${_canvasState.elements.length}',
            style: const TextStyle(fontSize: 12),
          ),
          const SizedBox(width: 16),
          Text(
            'Grid: ${_canvasState.showGrid ? 'On' : 'Off'}',
            style: const TextStyle(fontSize: 12),
          ),
          const SizedBox(width: 16),
          Text(
            'Snap: ${_canvasState.snapToGrid ? 'On' : 'Off'}',
            style: const TextStyle(fontSize: 12),
          ),
          const Spacer(),
          Text(
            '${widget.config.dpi.label} | ${widget.config.unit.label}',
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }

  void _handleMenuAction(String action) {
    switch (action) {
      case 'save':
        _saveProject();
        break;
      case 'load':
        _loadProject();
        break;
      case 'export_zpl':
        _exportZPL();
        break;
      case 'copy_zpl':
        _copyZPLToClipboard();
        break;
      case 'preview':
        _showZPLPreview();
        break;
    }
  }

  void _saveProject() async {
    final name = await _showInputDialog('Save Project', 'Enter project name');
    if (name != null && name.isNotEmpty) {
      final project = _canvasState.createProject(name);

      // Save to local storage
      final success = await _fileService.saveProjectLocally(project);

      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Project "$name" saved successfully'),
              duration: const Duration(seconds: 2),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to save project'),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    }
  }

  void _loadProject() async {
    final json = await _showInputDialog(
      'Load Project',
      'Paste project JSON',
      multiline: true,
    );

    if (json != null && json.isNotEmpty) {
      final project = _fileService.projectFromJson(json);
      if (project != null) {
        _canvasState.loadProject(project);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Loaded project: ${project.name}'),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Invalid project JSON'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  void _exportZPL() async {
    final zpl = _canvasState.generateZPL();
    await _fileService.copyToClipboard(zpl);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ZPL copied to clipboard'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _copyZPLToClipboard() async {
    final zpl = _canvasState.generateZPL();
    await Clipboard.setData(ClipboardData(text: zpl));

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ZPL copied to clipboard'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _showZPLPreview() {
    final zpl = _canvasState.generateZPL();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ZPLPreviewScreen(zpl: zpl, config: widget.config),
      ),
    );
  }

  Future<String?> _showInputDialog(
    String title,
    String hint, {
    bool multiline = false,
  }) async {
    final controller = TextEditingController();

    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: hint,
            border: const OutlineInputBorder(),
          ),
          maxLines: multiline ? 10 : 1,
          minLines: multiline ? 5 : 1,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
