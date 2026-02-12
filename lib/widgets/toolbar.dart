import 'package:flutter/material.dart';

import '../providers/canvas_state.dart';

/// Toolbar for the label editor - Figma-style tool selection
class EditorToolbar extends StatelessWidget {
  final CanvasState canvasState;

  const EditorToolbar({super.key, required this.canvasState});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      color: Colors.grey.shade100,
      child: Row(
        children: [
          // Tool selection (Figma-style)
          _buildToolsSection(),
          const VerticalDivider(),

          // Edit actions
          _buildEditActionsSection(),
          const VerticalDivider(),

          // View controls
          _buildViewControlsSection(),
          const VerticalDivider(),

          // Layer controls
          _buildLayerControlsSection(),

          const Spacer(),

          // Grid controls
          _buildGridControlsSection(),
        ],
      ),
    );
  }

  Widget _buildToolsSection() {
    final currentTool = canvasState.currentTool;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Pointer/Select tool
        _ToolbarToolButton(
          icon: Icons.near_me,
          tooltip: 'Select (V)',
          isActive: currentTool == EditorTool.pointer,
          onPressed: () => canvasState.setTool(EditorTool.pointer),
        ),
        const SizedBox(width: 4),
        // Divider between pointer and creation tools
        Container(width: 1, height: 24, color: Colors.grey.shade400),
        const SizedBox(width: 4),
        // Text tool
        _ToolbarToolButton(
          icon: Icons.text_fields,
          tooltip: 'Text (T)',
          isActive: currentTool == EditorTool.text,
          onPressed: () => canvasState.setTool(EditorTool.text),
        ),
        // Barcode tool
        _ToolbarToolButton(
          icon: Icons.view_week,
          tooltip: 'Barcode (B)',
          isActive: currentTool == EditorTool.barcode,
          onPressed: () => canvasState.setTool(EditorTool.barcode),
        ),
        // QR Code tool
        _ToolbarToolButton(
          icon: Icons.qr_code,
          tooltip: 'QR Code (Q)',
          isActive: currentTool == EditorTool.qrCode,
          onPressed: () => canvasState.setTool(EditorTool.qrCode),
        ),
        // Image tool
        _ToolbarToolButton(
          icon: Icons.image,
          tooltip: 'Image (I)',
          isActive: currentTool == EditorTool.image,
          onPressed: () => canvasState.setTool(EditorTool.image),
        ),
        // Line tool
        _ToolbarToolButton(
          icon: Icons.horizontal_rule,
          tooltip: 'Line (L)',
          isActive: currentTool == EditorTool.line,
          onPressed: () => canvasState.setTool(EditorTool.line),
        ),
        // Rectangle tool
        _ToolbarToolButton(
          icon: Icons.rectangle_outlined,
          tooltip: 'Rectangle (R)',
          isActive: currentTool == EditorTool.rectangle,
          onPressed: () => canvasState.setTool(EditorTool.rectangle),
        ),
      ],
    );
  }

  Widget _buildEditActionsSection() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ToolbarButton(
          icon: Icons.undo,
          tooltip: 'Undo',
          onPressed: canvasState.canUndo ? canvasState.undo : null,
        ),
        _ToolbarButton(
          icon: Icons.redo,
          tooltip: 'Redo',
          onPressed: canvasState.canRedo ? canvasState.redo : null,
        ),
        _ToolbarButton(
          icon: Icons.content_copy,
          tooltip: 'Duplicate',
          onPressed: canvasState.selectedElement != null
              ? canvasState.duplicateSelected
              : null,
        ),
        _ToolbarButton(
          icon: Icons.delete_outline,
          tooltip: 'Delete',
          onPressed: canvasState.selectedElement != null
              ? canvasState.removeSelectedElement
              : null,
        ),
      ],
    );
  }

  Widget _buildViewControlsSection() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ToolbarButton(
          icon: Icons.zoom_out,
          tooltip: 'Zoom Out',
          onPressed: canvasState.zoomOut,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            '${(canvasState.zoom * 100).round()}%',
            style: const TextStyle(fontSize: 12),
          ),
        ),
        _ToolbarButton(
          icon: Icons.zoom_in,
          tooltip: 'Zoom In',
          onPressed: canvasState.zoomIn,
        ),
        _ToolbarButton(
          icon: Icons.fit_screen,
          tooltip: 'Reset View',
          onPressed: canvasState.resetZoom,
        ),
      ],
    );
  }

  Widget _buildLayerControlsSection() {
    final hasSelection = canvasState.selectedElement != null;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ToolbarButton(
          icon: Icons.flip_to_front,
          tooltip: 'Bring to Front',
          onPressed: hasSelection
              ? () => canvasState.bringToFront(canvasState.selectedElement!)
              : null,
        ),
        _ToolbarButton(
          icon: Icons.flip_to_back,
          tooltip: 'Send to Back',
          onPressed: hasSelection
              ? () => canvasState.sendToBack(canvasState.selectedElement!)
              : null,
        ),
        _ToolbarButton(
          icon: Icons.arrow_upward,
          tooltip: 'Bring Forward',
          onPressed: hasSelection
              ? () => canvasState.bringForward(canvasState.selectedElement!)
              : null,
        ),
        _ToolbarButton(
          icon: Icons.arrow_downward,
          tooltip: 'Send Backward',
          onPressed: hasSelection
              ? () => canvasState.sendBackward(canvasState.selectedElement!)
              : null,
        ),
      ],
    );
  }

  Widget _buildGridControlsSection() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ToolbarToggleButton(
          icon: Icons.grid_4x4,
          tooltip: 'Toggle Grid',
          isActive: canvasState.showGrid,
          onPressed: canvasState.toggleGrid,
        ),
        _ToolbarToggleButton(
          icon: Icons.grid_on,
          tooltip: 'Snap to Grid',
          isActive: canvasState.snapToGrid,
          onPressed: canvasState.toggleSnapToGrid,
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 80,
          child: DropdownButtonFormField<int>(
            initialValue: canvasState.gridSize,
            decoration: const InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              border: OutlineInputBorder(),
            ),
            items: [10, 20, 25, 50, 100].map((size) {
              return DropdownMenuItem(
                value: size,
                child: Text('$size', style: const TextStyle(fontSize: 12)),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                canvasState.setGridSize(value);
              }
            },
          ),
        ),
      ],
    );
  }
}

class _ToolbarButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  const _ToolbarButton({
    required this.icon,
    required this.tooltip,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon, size: 20),
      tooltip: tooltip,
      onPressed: onPressed,
      color: onPressed != null ? Colors.grey.shade800 : Colors.grey.shade400,
    );
  }
}

class _ToolbarToggleButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool isActive;
  final VoidCallback onPressed;

  const _ToolbarToggleButton({
    required this.icon,
    required this.tooltip,
    required this.isActive,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon, size: 20),
      tooltip: tooltip,
      onPressed: onPressed,
      color: isActive ? Colors.deepPurple : Colors.grey.shade400,
      style: IconButton.styleFrom(
        backgroundColor: isActive
            ? Colors.deepPurple.withValues(alpha: 0.1)
            : null,
      ),
    );
  }
}

/// Tool button with prominent selection state (like Figma toolbar)
class _ToolbarToolButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool isActive;
  final VoidCallback onPressed;

  const _ToolbarToolButton({
    required this.icon,
    required this.tooltip,
    required this.isActive,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isActive ? Colors.deepPurple : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(
            icon,
            size: 20,
            color: isActive ? Colors.white : Colors.grey.shade700,
          ),
        ),
      ),
    );
  }
}
