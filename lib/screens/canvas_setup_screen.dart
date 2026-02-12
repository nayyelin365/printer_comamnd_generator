import 'package:flutter/material.dart';

import '../models/models.dart';
import 'label_editor_screen.dart';

/// Screen for configuring label dimensions, DPI, and units
class CanvasSetupScreen extends StatefulWidget {
  const CanvasSetupScreen({super.key});

  @override
  State<CanvasSetupScreen> createState() => _CanvasSetupScreenState();
}

class _CanvasSetupScreenState extends State<CanvasSetupScreen> {
  final _formKey = GlobalKey<FormState>();

  double _width = 4.0;
  double _height = 6.0;
  PrinterDPI _dpi = PrinterDPI.dpi300;
  MeasurementUnit _unit = MeasurementUnit.inch;

  final _widthController = TextEditingController(text: '4.0');
  final _heightController = TextEditingController(text: '6.0');

  LabelConfig get _currentConfig =>
      LabelConfig(width: _width, height: _height, dpi: _dpi, unit: _unit);

  @override
  void dispose() {
    _widthController.dispose();
    _heightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ZPL Label Designer'),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.label_outline,
                        size: 64,
                        color: Colors.deepPurple,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Label Configuration',
                        style: Theme.of(context).textTheme.headlineSmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Configure your label dimensions and printer settings',
                        style: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.copyWith(color: Colors.grey),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 32),

                      // Unit selection
                      _buildSectionTitle('Measurement Unit'),
                      const SizedBox(height: 8),
                      SegmentedButton<MeasurementUnit>(
                        segments: MeasurementUnit.values.map((unit) {
                          return ButtonSegment<MeasurementUnit>(
                            value: unit,
                            label: Text(unit.label),
                            icon: Icon(
                              unit == MeasurementUnit.inch
                                  ? Icons.straighten
                                  : Icons.square_foot,
                            ),
                          );
                        }).toList(),
                        selected: {_unit},
                        onSelectionChanged: (Set<MeasurementUnit> selection) {
                          setState(() {
                            _unit = selection.first;
                            // Convert values when switching units
                            if (_unit == MeasurementUnit.mm) {
                              _width = _width * 25.4;
                              _height = _height * 25.4;
                            } else {
                              _width = _width / 25.4;
                              _height = _height / 25.4;
                            }
                            _widthController.text = _width.toStringAsFixed(2);
                            _heightController.text = _height.toStringAsFixed(2);
                          });
                        },
                      ),
                      const SizedBox(height: 24),

                      // Dimensions
                      _buildSectionTitle('Label Dimensions'),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _widthController,
                              decoration: InputDecoration(
                                labelText: 'Width',
                                suffixText: _unit == MeasurementUnit.inch
                                    ? 'in'
                                    : 'mm',
                                border: const OutlineInputBorder(),
                              ),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              validator: _validateDimension,
                              onChanged: (value) {
                                final parsed = double.tryParse(value);
                                if (parsed != null) {
                                  setState(() => _width = parsed);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              controller: _heightController,
                              decoration: InputDecoration(
                                labelText: 'Height',
                                suffixText: _unit == MeasurementUnit.inch
                                    ? 'in'
                                    : 'mm',
                                border: const OutlineInputBorder(),
                              ),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              validator: _validateDimension,
                              onChanged: (value) {
                                final parsed = double.tryParse(value);
                                if (parsed != null) {
                                  setState(() => _height = parsed);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // DPI selection
                      _buildSectionTitle('Printer DPI'),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<PrinterDPI>(
                        initialValue: _dpi,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.print),
                        ),
                        items: PrinterDPI.values.map((dpi) {
                          return DropdownMenuItem<PrinterDPI>(
                            value: dpi,
                            child: Text(dpi.label),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _dpi = value);
                          }
                        },
                      ),
                      const SizedBox(height: 32),

                      // Calculated dimensions display
                      _buildDimensionsPreview(),
                      const SizedBox(height: 32),

                      // Common presets
                      _buildSectionTitle('Quick Presets'),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildPresetChip('4x6"', 4, 6, MeasurementUnit.inch),
                          _buildPresetChip('4x4"', 4, 4, MeasurementUnit.inch),
                          _buildPresetChip('2x1"', 2, 1, MeasurementUnit.inch),
                          _buildPresetChip('3x2"', 3, 2, MeasurementUnit.inch),
                          _buildPresetChip(
                            '100x50mm',
                            100,
                            50,
                            MeasurementUnit.mm,
                          ),
                          _buildPresetChip(
                            '50x25mm',
                            50,
                            25,
                            MeasurementUnit.mm,
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),

                      // Create button
                      FilledButton.icon(
                        onPressed: _createLabel,
                        icon: const Icon(Icons.arrow_forward),
                        label: const Text('Create Label'),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 14,
        color: Colors.deepPurple,
      ),
    );
  }

  Widget _buildDimensionsPreview() {
    final config = _currentConfig;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.deepPurple.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.deepPurple.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.grid_4x4, color: Colors.deepPurple),
              const SizedBox(width: 8),
              const Text(
                'Calculated Dimensions',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.deepPurple,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildDimensionCard('Width', '${config.widthInDots}', 'dots'),
              Container(
                width: 1,
                height: 40,
                color: Colors.deepPurple.withValues(alpha: 0.3),
              ),
              _buildDimensionCard('Height', '${config.heightInDots}', 'dots'),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '${config.widthInDots} x ${config.heightInDots} dots @ ${config.dpi.value} DPI',
            style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildDimensionCard(String label, String value, String unit) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.deepPurple,
          ),
        ),
        Text(unit, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
      ],
    );
  }

  Widget _buildPresetChip(
    String label,
    double width,
    double height,
    MeasurementUnit unit,
  ) {
    return ActionChip(
      label: Text(label),
      onPressed: () {
        setState(() {
          _unit = unit;
          _width = width;
          _height = height;
          _widthController.text = width.toString();
          _heightController.text = height.toString();
        });
      },
    );
  }

  String? _validateDimension(String? value) {
    if (value == null || value.isEmpty) {
      return 'Required';
    }
    final parsed = double.tryParse(value);
    if (parsed == null) {
      return 'Invalid number';
    }
    if (parsed <= 0) {
      return 'Must be positive';
    }
    final minValue = _unit == MeasurementUnit.inch ? 0.5 : 10;
    if (parsed < minValue) {
      return 'Min: $minValue';
    }
    return null;
  }

  void _createLabel() {
    if (_formKey.currentState?.validate() ?? false) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => LabelEditorScreen(config: _currentConfig),
        ),
      );
    }
  }
}
