import '../models/models.dart';

/// Service for generating ZPL code from label elements
class ZPLGeneratorService {
  /// Generate complete ZPL code for a label
  String generateZPL({
    required LabelConfig config,
    required List<LabelElement> elements,
  }) {
    final buffer = StringBuffer();

    // Start format
    buffer.writeln('^XA');

    // Set print width
    buffer.writeln('^PW${config.widthInDots}');

    // Set label length
    buffer.writeln('^LL${config.heightInDots}');

    // Set label home position
    buffer.writeln('^LH0,0');

    // Sort elements by layer order and generate ZPL for each
    final sortedElements = List<LabelElement>.from(elements)
      ..sort((a, b) => a.layerOrder.compareTo(b.layerOrder));

    for (final element in sortedElements) {
      final zpl = element.generateZPL();
      if (zpl.isNotEmpty) {
        buffer.write(zpl);
      }
    }

    // End format
    buffer.writeln('^XZ');

    return buffer.toString();
  }

  /// Generate ZPL with optional label quantity
  String generateZPLWithQuantity({
    required LabelConfig config,
    required List<LabelElement> elements,
    int quantity = 1,
  }) {
    final buffer = StringBuffer();

    buffer.writeln('^XA');
    buffer.writeln('^PW${config.widthInDots}');
    buffer.writeln('^LL${config.heightInDots}');
    buffer.writeln('^LH0,0');

    final sortedElements = List<LabelElement>.from(elements)
      ..sort((a, b) => a.layerOrder.compareTo(b.layerOrder));

    for (final element in sortedElements) {
      final zpl = element.generateZPL();
      if (zpl.isNotEmpty) {
        buffer.write(zpl);
      }
    }

    // Print quantity
    if (quantity > 1) {
      buffer.writeln('^PQ$quantity');
    }

    buffer.writeln('^XZ');

    return buffer.toString();
  }

  /// Format ZPL for display (with proper indentation)
  String formatZPLForDisplay(String zpl) {
    final lines = zpl.split('\n');
    final buffer = StringBuffer();

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isNotEmpty) {
        buffer.writeln(trimmed);
      }
    }

    return buffer.toString();
  }

  /// Validate ZPL syntax (basic validation)
  List<String> validateZPL(String zpl) {
    final errors = <String>[];

    if (!zpl.contains('^XA')) {
      errors.add('Missing ^XA (start format command)');
    }

    if (!zpl.contains('^XZ')) {
      errors.add('Missing ^XZ (end format command)');
    }

    // Check for balanced ^FO and ^FS
    final foCount = RegExp(r'\^FO').allMatches(zpl).length;
    final fsCount = RegExp(r'\^FS').allMatches(zpl).length;

    if (foCount != fsCount) {
      errors.add('Unbalanced ^FO ($foCount) and ^FS ($fsCount) commands');
    }

    return errors;
  }
}
