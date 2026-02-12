import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/models.dart';
import '../services/services.dart';

/// Screen for previewing generated ZPL code
class ZPLPreviewScreen extends StatefulWidget {
  final String zpl;
  final LabelConfig config;

  const ZPLPreviewScreen({super.key, required this.zpl, required this.config});

  @override
  State<ZPLPreviewScreen> createState() => _ZPLPreviewScreenState();
}

class _ZPLPreviewScreenState extends State<ZPLPreviewScreen> {
  final ZPLGeneratorService _zplService = ZPLGeneratorService();
  late String _formattedZPL;
  List<String> _validationErrors = [];
  bool _showLineNumbers = true;

  @override
  void initState() {
    super.initState();
    _formattedZPL = _zplService.formatZPLForDisplay(widget.zpl);
    _validationErrors = _zplService.validateZPL(widget.zpl);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ZPL Preview'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: Icon(
              _showLineNumbers
                  ? Icons.format_list_numbered
                  : Icons.format_list_bulleted,
            ),
            tooltip: 'Toggle Line Numbers',
            onPressed: () {
              setState(() => _showLineNumbers = !_showLineNumbers);
            },
          ),
          IconButton(
            icon: const Icon(Icons.copy),
            tooltip: 'Copy to Clipboard',
            onPressed: _copyToClipboard,
          ),
        ],
      ),
      body: Column(
        children: [
          // Info bar
          _buildInfoBar(),
          // Validation warnings
          if (_validationErrors.isNotEmpty) _buildValidationBar(),
          // ZPL code display
          Expanded(
            child: Row(
              children: [
                // Code view
                Expanded(flex: 2, child: _buildCodeView()),
                // Info panel
                const VerticalDivider(width: 1),
                SizedBox(width: 280, child: _buildInfoPanel()),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _copyToClipboard,
        icon: const Icon(Icons.copy),
        label: const Text('Copy ZPL'),
      ),
    );
  }

  Widget _buildInfoBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: Colors.grey.shade100,
      child: Row(
        children: [
          Icon(Icons.info_outline, color: Colors.blue.shade700, size: 20),
          const SizedBox(width: 8),
          Text(
            'Label: ${widget.config.widthInDots} x ${widget.config.heightInDots} dots @ ${widget.config.dpi.value} DPI',
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          const Spacer(),
          Text(
            '${_formattedZPL.split('\n').length} lines | ${_formattedZPL.length} characters',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildValidationBar() {
    return Container(
      padding: const EdgeInsets.all(12),
      color: Colors.orange.shade50,
      child: Row(
        children: [
          Icon(Icons.warning_amber, color: Colors.orange.shade700, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Validation warnings: ${_validationErrors.join(', ')}',
              style: TextStyle(color: Colors.orange.shade900),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCodeView() {
    final lines = _formattedZPL.split('\n');

    return Container(
      color: Colors.grey.shade900,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (int i = 0; i < lines.length; i++)
              _buildCodeLine(i + 1, lines[i]),
          ],
        ),
      ),
    );
  }

  Widget _buildCodeLine(int lineNumber, String code) {
    final isCommand = code.startsWith('^');
    final isStartEnd = code.contains('^XA') || code.contains('^XZ');
    final isFieldOrigin = code.contains('^FO');
    final isData = code.contains('^FD');

    Color textColor = Colors.grey.shade300;
    if (isStartEnd) {
      textColor = Colors.green.shade400;
    } else if (isFieldOrigin) {
      textColor = Colors.blue.shade300;
    } else if (isData) {
      textColor = Colors.orange.shade300;
    } else if (isCommand) {
      textColor = Colors.purple.shade300;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_showLineNumbers)
            SizedBox(
              width: 40,
              child: Text(
                '$lineNumber',
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 13,
                  color: Colors.grey.shade600,
                ),
                textAlign: TextAlign.right,
              ),
            ),
          if (_showLineNumbers) const SizedBox(width: 16),
          Expanded(
            child: SelectableText(
              code,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 13,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoPanel() {
    return Container(
      color: Colors.grey.shade50,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'ZPL Command Reference',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 16),
            _buildCommandInfo('^XA', 'Start Format', 'Begins the label format'),
            _buildCommandInfo('^XZ', 'End Format', 'Ends the label format'),
            _buildCommandInfo(
              '^PW',
              'Print Width',
              'Sets the print width in dots',
            ),
            _buildCommandInfo(
              '^LL',
              'Label Length',
              'Sets the label length in dots',
            ),
            _buildCommandInfo(
              '^FO',
              'Field Origin',
              'Sets field position (x,y)',
            ),
            _buildCommandInfo(
              '^FD',
              'Field Data',
              'Contains the data to print',
            ),
            _buildCommandInfo(
              '^FS',
              'Field Separator',
              'Ends the current field',
            ),
            _buildCommandInfo('^A', 'Font', 'Specifies the font to use'),
            _buildCommandInfo('^BC', 'Code 128', 'Prints Code 128 barcode'),
            _buildCommandInfo('^BQ', 'QR Code', 'Prints QR code'),
            _buildCommandInfo('^GB', 'Graphic Box', 'Draws a box/line'),
            _buildCommandInfo(
              '^GFA',
              'Graphic Field',
              'Prints graphic from ASCII hex',
            ),
            const SizedBox(height: 24),
            const Text(
              'Label Settings',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 12),
            _buildSettingRow('Width', '${widget.config.widthInDots} dots'),
            _buildSettingRow('Height', '${widget.config.heightInDots} dots'),
            _buildSettingRow('DPI', '${widget.config.dpi.value}'),
            _buildSettingRow('Unit', widget.config.unit.label),
            _buildSettingRow(
              'Physical Width',
              '${widget.config.width.toStringAsFixed(2)} ${widget.config.unit == MeasurementUnit.inch ? 'in' : 'mm'}',
            ),
            _buildSettingRow(
              'Physical Height',
              '${widget.config.height.toStringAsFixed(2)} ${widget.config.unit == MeasurementUnit.inch ? 'in' : 'mm'}',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCommandInfo(String command, String name, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.deepPurple.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              command,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 12,
                  ),
                ),
                Text(
                  description,
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey.shade600)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  void _copyToClipboard() async {
    await Clipboard.setData(ClipboardData(text: widget.zpl));

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ZPL copied to clipboard'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }
}
