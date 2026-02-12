import 'package:flutter/material.dart';

import '../models/models.dart';

/// Property panel for editing element properties
class PropertyPanel extends StatelessWidget {
  final LabelElement element;
  final Function(LabelElement) onUpdate;
  final VoidCallback onDelete;

  const PropertyPanel({
    super.key,
    required this.element,
    required this.onUpdate,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Element type header
        _buildHeader(context),
        const SizedBox(height: 16),

        // Common properties
        _buildPositionSection(),
        const Divider(),
        _buildSizeSection(),
        const Divider(),
        _buildRotationSection(),
        const Divider(),

        // Element-specific properties
        _buildElementSpecificProperties(),
        const Divider(),

        // Actions
        _buildActionsSection(),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.deepPurple.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          _getElementIcon(),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              element.displayName,
              style: const TextStyle(fontWeight: FontWeight.bold),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _getElementIcon() {
    switch (element.type) {
      case ElementType.text:
        return const Icon(Icons.text_fields, color: Colors.deepPurple);
      case ElementType.barcode:
        return const Icon(Icons.view_week, color: Colors.deepPurple);
      case ElementType.qrCode:
        return const Icon(Icons.qr_code, color: Colors.deepPurple);
      case ElementType.image:
        return const Icon(Icons.image, color: Colors.deepPurple);
      case ElementType.line:
        return const Icon(Icons.horizontal_rule, color: Colors.deepPurple);
      case ElementType.rectangle:
        return const Icon(Icons.rectangle_outlined, color: Colors.deepPurple);
    }
  }

  Widget _buildPositionSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle('Position'),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _NumberField(
                label: 'X',
                value: element.x,
                onChanged: (value) {
                  element.x = value;
                  onUpdate(element);
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _NumberField(
                label: 'Y',
                value: element.y,
                onChanged: (value) {
                  element.y = value;
                  onUpdate(element);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSizeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle('Size'),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _NumberField(
                label: 'Width',
                value: element.width,
                onChanged: (value) {
                  element.width = value;
                  onUpdate(element);
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _NumberField(
                label: 'Height',
                value: element.height,
                onChanged: (value) {
                  element.height = value;
                  onUpdate(element);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRotationSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle('Rotation'),
        const SizedBox(height: 8),
        SegmentedButton<ElementRotation>(
          segments: ElementRotation.values.map((r) {
            return ButtonSegment<ElementRotation>(
              value: r,
              label: Text(r.label),
            );
          }).toList(),
          selected: {element.rotation},
          onSelectionChanged: (selection) {
            element.rotation = selection.first;
            onUpdate(element);
          },
        ),
      ],
    );
  }

  Widget _buildElementSpecificProperties() {
    switch (element.type) {
      case ElementType.text:
        return TextElementProperties(
          element: element as TextElement,
          onUpdate: onUpdate,
        );
      case ElementType.barcode:
        return BarcodeElementProperties(
          element: element as BarcodeElement,
          onUpdate: onUpdate,
        );
      case ElementType.qrCode:
        return QRCodeElementProperties(
          element: element as QRCodeElement,
          onUpdate: onUpdate,
        );
      case ElementType.image:
        return ImageElementProperties(
          element: element as ImageElement,
          onUpdate: onUpdate,
        );
      case ElementType.line:
        return LineElementProperties(
          element: element as LineElement,
          onUpdate: onUpdate,
        );
      case ElementType.rectangle:
        return RectangleElementProperties(
          element: element as RectangleElement,
          onUpdate: onUpdate,
        );
    }
  }

  Widget _buildActionsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionTitle('Actions'),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: onDelete,
          icon: const Icon(Icons.delete_outline, color: Colors.red),
          label: const Text(
            'Delete Element',
            style: TextStyle(color: Colors.red),
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 13,
        color: Colors.deepPurple,
      ),
    );
  }
}

class _NumberField extends StatefulWidget {
  final String label;
  final int value;
  final Function(int) onChanged;
  final int min;
  final int max;

  const _NumberField({
    required this.label,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 10000,
  });

  @override
  State<_NumberField> createState() => _NumberFieldState();
}

class _NumberFieldState extends State<_NumberField> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value.toString());
  }

  @override
  void didUpdateWidget(_NumberField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _controller.text = widget.value.toString();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      decoration: InputDecoration(
        labelText: widget.label,
        isDense: true,
        border: const OutlineInputBorder(),
        suffixText: 'dots',
      ),
      keyboardType: TextInputType.number,
      onChanged: (value) {
        final parsed = int.tryParse(value);
        if (parsed != null) {
          widget.onChanged(parsed.clamp(widget.min, widget.max));
        }
      },
    );
  }
}

// Text element properties
class TextElementProperties extends StatefulWidget {
  final TextElement element;
  final Function(LabelElement) onUpdate;

  const TextElementProperties({
    super.key,
    required this.element,
    required this.onUpdate,
  });

  @override
  State<TextElementProperties> createState() => _TextElementPropertiesState();
}

class _TextElementPropertiesState extends State<TextElementProperties> {
  late TextEditingController _contentController;

  @override
  void initState() {
    super.initState();
    _contentController = TextEditingController(text: widget.element.content);
  }

  @override
  void didUpdateWidget(TextElementProperties oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.element.id != widget.element.id) {
      _contentController.text = widget.element.content;
    }
  }

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle('Text Properties'),
        const SizedBox(height: 8),
        TextField(
          controller: _contentController,
          decoration: const InputDecoration(
            labelText: 'Content',
            border: OutlineInputBorder(),
          ),
          onChanged: (value) {
            widget.element.content = value;
            widget.onUpdate(widget.element);
          },
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _NumberField(
                label: 'Font Size',
                value: widget.element.fontSize,
                onChanged: (value) {
                  widget.element.fontSize = value;
                  widget.onUpdate(widget.element);
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _NumberField(
                label: 'Font Width',
                value: widget.element.fontWidth,
                onChanged: (value) {
                  widget.element.fontWidth = value;
                  widget.onUpdate(widget.element);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          title: const Text('Reverse Print'),
          subtitle: const Text('White text on black background'),
          value: widget.element.reversePrint,
          onChanged: (value) {
            widget.element.reversePrint = value;
            widget.onUpdate(widget.element);
          },
        ),
        SwitchListTile(
          title: const Text('Field Block'),
          subtitle: const Text('Enable text wrapping'),
          value: widget.element.useFieldBlock,
          onChanged: (value) {
            widget.element.useFieldBlock = value;
            widget.onUpdate(widget.element);
          },
        ),
        if (widget.element.useFieldBlock) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _NumberField(
                  label: 'Block Width',
                  value: widget.element.fieldBlockWidth,
                  onChanged: (value) {
                    widget.element.fieldBlockWidth = value;
                    widget.onUpdate(widget.element);
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _NumberField(
                  label: 'Max Lines',
                  value: widget.element.fieldBlockMaxLines,
                  min: 1,
                  max: 100,
                  onChanged: (value) {
                    widget.element.fieldBlockMaxLines = value;
                    widget.onUpdate(widget.element);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: Key('justification_${widget.element.id}'),
            initialValue: widget.element.fieldBlockJustification,
            decoration: const InputDecoration(
              labelText: 'Justification',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'L', child: Text('Left')),
              DropdownMenuItem(value: 'C', child: Text('Center')),
              DropdownMenuItem(value: 'R', child: Text('Right')),
              DropdownMenuItem(value: 'J', child: Text('Justified')),
            ],
            onChanged: (value) {
              if (value != null) {
                widget.element.fieldBlockJustification = value;
                widget.onUpdate(widget.element);
              }
            },
          ),
        ],
      ],
    );
  }
}

// Barcode element properties
class BarcodeElementProperties extends StatefulWidget {
  final BarcodeElement element;
  final Function(LabelElement) onUpdate;

  const BarcodeElementProperties({
    super.key,
    required this.element,
    required this.onUpdate,
  });

  @override
  State<BarcodeElementProperties> createState() =>
      _BarcodeElementPropertiesState();
}

class _BarcodeElementPropertiesState extends State<BarcodeElementProperties> {
  late TextEditingController _dataController;

  @override
  void initState() {
    super.initState();
    _dataController = TextEditingController(text: widget.element.data);
  }

  @override
  void didUpdateWidget(BarcodeElementProperties oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.element.id != widget.element.id) {
      _dataController.text = widget.element.data;
    }
  }

  @override
  void dispose() {
    _dataController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle('Barcode Properties'),
        const SizedBox(height: 8),
        TextField(
          controller: _dataController,
          decoration: const InputDecoration(
            labelText: 'Data',
            border: OutlineInputBorder(),
          ),
          onChanged: (value) {
            widget.element.data = value;
            widget.onUpdate(widget.element);
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<BarcodeType>(
          key: Key('barcode_type_${widget.element.id}'),
          initialValue: widget.element.barcodeType,
          decoration: const InputDecoration(
            labelText: 'Barcode Type',
            border: OutlineInputBorder(),
          ),
          items: BarcodeType.values.map((type) {
            return DropdownMenuItem(value: type, child: Text(type.label));
          }).toList(),
          onChanged: (value) {
            if (value != null) {
              widget.element.barcodeType = value;
              widget.onUpdate(widget.element);
            }
          },
        ),
        const SizedBox(height: 12),
        _NumberField(
          label: 'Barcode Height',
          value: widget.element.barcodeHeight,
          onChanged: (value) {
            widget.element.barcodeHeight = value;
            widget.onUpdate(widget.element);
          },
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _NumberField(
                label: 'Module Width',
                value: widget.element.moduleWidth,
                min: 1,
                max: 10,
                onChanged: (value) {
                  widget.element.moduleWidth = value;
                  widget.onUpdate(widget.element);
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _NumberField(
                label: 'Wide Bar Ratio',
                value: widget.element.wideBarRatio,
                min: 2,
                max: 5,
                onChanged: (value) {
                  widget.element.wideBarRatio = value;
                  widget.onUpdate(widget.element);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          title: const Text('Show Text'),
          subtitle: const Text('Display barcode data below'),
          value: widget.element.showText,
          onChanged: (value) {
            widget.element.showText = value;
            widget.onUpdate(widget.element);
          },
        ),
      ],
    );
  }
}

// QR Code element properties
class QRCodeElementProperties extends StatefulWidget {
  final QRCodeElement element;
  final Function(LabelElement) onUpdate;

  const QRCodeElementProperties({
    super.key,
    required this.element,
    required this.onUpdate,
  });

  @override
  State<QRCodeElementProperties> createState() =>
      _QRCodeElementPropertiesState();
}

class _QRCodeElementPropertiesState extends State<QRCodeElementProperties> {
  late TextEditingController _dataController;

  @override
  void initState() {
    super.initState();
    _dataController = TextEditingController(text: widget.element.data);
  }

  @override
  void didUpdateWidget(QRCodeElementProperties oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.element.id != widget.element.id) {
      _dataController.text = widget.element.data;
    }
  }

  @override
  void dispose() {
    _dataController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle('QR Code Properties'),
        const SizedBox(height: 8),
        TextField(
          controller: _dataController,
          decoration: const InputDecoration(
            labelText: 'Data',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
          onChanged: (value) {
            widget.element.data = value;
            widget.onUpdate(widget.element);
          },
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<int>(
                key: Key('qr_model_${widget.element.id}'),
                initialValue: widget.element.model,
                decoration: const InputDecoration(
                  labelText: 'Model',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 1, child: Text('Model 1')),
                  DropdownMenuItem(value: 2, child: Text('Model 2')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    widget.element.model = value;
                    widget.onUpdate(widget.element);
                  }
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _NumberField(
                label: 'Magnification',
                value: widget.element.magnification,
                min: 1,
                max: 10,
                onChanged: (value) {
                  widget.element.magnification = value;
                  widget.onUpdate(widget.element);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<QRErrorCorrection>(
          key: Key('qr_ec_${widget.element.id}'),
          initialValue: widget.element.errorCorrection,
          decoration: const InputDecoration(
            labelText: 'Error Correction',
            border: OutlineInputBorder(),
          ),
          items: QRErrorCorrection.values.map((ec) {
            return DropdownMenuItem(value: ec, child: Text(ec.label));
          }).toList(),
          onChanged: (value) {
            if (value != null) {
              widget.element.errorCorrection = value;
              widget.onUpdate(widget.element);
            }
          },
        ),
      ],
    );
  }
}

// Image element properties
class ImageElementProperties extends StatelessWidget {
  final ImageElement element;
  final Function(LabelElement) onUpdate;

  const ImageElementProperties({
    super.key,
    required this.element,
    required this.onUpdate,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle('Image Properties'),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              Icon(Icons.image, size: 48, color: Colors.grey.shade400),
              const SizedBox(height: 8),
              const Text(
                'Image support requires file picker',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 8),
              const Text(
                'Images will be converted to monochrome ^GFA format',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Text(
                'ZPL Size: ${element.imageWidth}x${element.imageHeight}',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// Line element properties
class LineElementProperties extends StatelessWidget {
  final LineElement element;
  final Function(LabelElement) onUpdate;

  const LineElementProperties({
    super.key,
    required this.element,
    required this.onUpdate,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle('Line Properties'),
        const SizedBox(height: 8),
        _NumberField(
          label: 'Thickness',
          value: element.thickness,
          min: 1,
          max: 100,
          onChanged: (value) {
            element.thickness = value;
            onUpdate(element);
          },
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          title: const Text('Horizontal'),
          subtitle: Text(
            element.isHorizontal ? 'Horizontal line' : 'Vertical line',
          ),
          value: element.isHorizontal,
          onChanged: (value) {
            element.isHorizontal = value;
            onUpdate(element);
          },
        ),
      ],
    );
  }
}

// Rectangle element properties
class RectangleElementProperties extends StatelessWidget {
  final RectangleElement element;
  final Function(LabelElement) onUpdate;

  const RectangleElementProperties({
    super.key,
    required this.element,
    required this.onUpdate,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle('Rectangle Properties'),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _NumberField(
                label: 'Border Thickness',
                value: element.borderThickness,
                min: 1,
                max: 100,
                onChanged: (value) {
                  element.borderThickness = value;
                  onUpdate(element);
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _NumberField(
                label: 'Corner Radius',
                value: element.cornerRadius,
                onChanged: (value) {
                  element.cornerRadius = value;
                  onUpdate(element);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          title: const Text('Filled'),
          subtitle: const Text('Fill rectangle with black'),
          value: element.filled,
          onChanged: (value) {
            element.filled = value;
            onUpdate(element);
          },
        ),
      ],
    );
  }
}
