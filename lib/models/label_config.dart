/// Supported DPI values for Zebra printers
enum PrinterDPI {
  dpi203(203, '203 DPI'),
  dpi300(300, '300 DPI'),
  dpi600(600, '600 DPI');

  final int value;
  final String label;

  const PrinterDPI(this.value, this.label);
}

/// Unit of measurement
enum MeasurementUnit {
  inch('Inch'),
  mm('Millimeter');

  final String label;

  const MeasurementUnit(this.label);
}

/// Label configuration model
class LabelConfig {
  final double width;
  final double height;
  final PrinterDPI dpi;
  final MeasurementUnit unit;

  const LabelConfig({
    required this.width,
    required this.height,
    required this.dpi,
    required this.unit,
  });

  /// Convert width to dots based on DPI
  int get widthInDots {
    final widthInInches = unit == MeasurementUnit.inch ? width : width / 25.4;
    return (widthInInches * dpi.value).round();
  }

  /// Convert height to dots based on DPI
  int get heightInDots {
    final heightInInches = unit == MeasurementUnit.inch
        ? height
        : height / 25.4;
    return (heightInInches * dpi.value).round();
  }

  /// Convert dots to display units
  double dotsToUnits(int dots) {
    final inches = dots / dpi.value;
    return unit == MeasurementUnit.inch ? inches : inches * 25.4;
  }

  /// Convert units to dots
  int unitsToDots(double value) {
    final inches = unit == MeasurementUnit.inch ? value : value / 25.4;
    return (inches * dpi.value).round();
  }

  LabelConfig copyWith({
    double? width,
    double? height,
    PrinterDPI? dpi,
    MeasurementUnit? unit,
  }) {
    return LabelConfig(
      width: width ?? this.width,
      height: height ?? this.height,
      dpi: dpi ?? this.dpi,
      unit: unit ?? this.unit,
    );
  }

  Map<String, dynamic> toJson() => {
    'width': width,
    'height': height,
    'dpi': dpi.value,
    'unit': unit.name,
  };

  factory LabelConfig.fromJson(Map<String, dynamic> json) {
    return LabelConfig(
      width: (json['width'] as num).toDouble(),
      height: (json['height'] as num).toDouble(),
      dpi: PrinterDPI.values.firstWhere(
        (d) => d.value == json['dpi'],
        orElse: () => PrinterDPI.dpi203,
      ),
      unit: MeasurementUnit.values.firstWhere(
        (u) => u.name == json['unit'],
        orElse: () => MeasurementUnit.inch,
      ),
    );
  }

  /// Default label configuration (4x6 inch at 300 DPI)
  static const defaultConfig = LabelConfig(
    width: 4,
    height: 6,
    dpi: PrinterDPI.dpi300,
    unit: MeasurementUnit.inch,
  );
}
