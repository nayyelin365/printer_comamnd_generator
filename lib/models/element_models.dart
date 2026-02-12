import 'dart:typed_data';

/// Rotation angle for elements
enum ElementRotation {
  r0(0, 'N', '0°'),
  r90(90, 'R', '90°'),
  r180(180, 'I', '180°'),
  r270(270, 'B', '270°');

  final int degrees;
  final String zplCode;
  final String label;

  const ElementRotation(this.degrees, this.zplCode, this.label);

  static ElementRotation fromDegrees(int degrees) {
    return ElementRotation.values.firstWhere(
      (r) => r.degrees == degrees % 360,
      orElse: () => ElementRotation.r0,
    );
  }
}

/// Barcode types supported
enum BarcodeType {
  code128('Code 128', 'C'),
  code39('Code 39', '3'),
  ean13('EAN-13', 'E');

  final String label;
  final String zplCode;

  const BarcodeType(this.label, this.zplCode);
}

/// QR Code error correction levels
enum QRErrorCorrection {
  h('H - High', 'H'),
  q('Q - Quartile', 'Q'),
  m('M - Medium', 'M'),
  l('L - Low', 'L');

  final String label;
  final String zplCode;

  const QRErrorCorrection(this.label, this.zplCode);
}

/// Base element type
enum ElementType { text, barcode, qrCode, image, line, rectangle }

/// Base class for all label elements
abstract class LabelElement {
  final String id;
  int x; // Position in dots
  int y; // Position in dots
  int width; // Width in dots
  int height; // Height in dots
  ElementRotation rotation;
  int layerOrder;
  bool isSelected;
  bool isLocked;

  LabelElement({
    required this.id,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    this.rotation = ElementRotation.r0,
    this.layerOrder = 0,
    this.isSelected = false,
    this.isLocked = false,
  });

  ElementType get type;
  String get displayName;
  LabelElement copyWith();
  Map<String, dynamic> toJson();
  String generateZPL();
}

/// Text element
class TextElement extends LabelElement {
  String content;
  int fontSize; // Height in dots
  int fontWidth; // Width in dots (0 = auto)
  String fontName; // ZPL font (0 = default scalable)
  bool reversePrint;
  bool useFieldBlock;
  int fieldBlockWidth;
  int fieldBlockMaxLines;
  String fieldBlockJustification; // L, C, R, J

  TextElement({
    required super.id,
    required super.x,
    required super.y,
    super.width = 200,
    super.height = 50,
    super.rotation,
    super.layerOrder,
    super.isSelected,
    super.isLocked,
    this.content = 'Text',
    this.fontSize = 30,
    this.fontWidth = 0,
    this.fontName = '0',
    this.reversePrint = false,
    this.useFieldBlock = false,
    this.fieldBlockWidth = 200,
    this.fieldBlockMaxLines = 1,
    this.fieldBlockJustification = 'L',
  });

  @override
  ElementType get type => ElementType.text;

  @override
  String get displayName => 'Text: $content';

  @override
  TextElement copyWith({
    String? id,
    int? x,
    int? y,
    int? width,
    int? height,
    ElementRotation? rotation,
    int? layerOrder,
    bool? isSelected,
    bool? isLocked,
    String? content,
    int? fontSize,
    int? fontWidth,
    String? fontName,
    bool? reversePrint,
    bool? useFieldBlock,
    int? fieldBlockWidth,
    int? fieldBlockMaxLines,
    String? fieldBlockJustification,
  }) {
    return TextElement(
      id: id ?? this.id,
      x: x ?? this.x,
      y: y ?? this.y,
      width: width ?? this.width,
      height: height ?? this.height,
      rotation: rotation ?? this.rotation,
      layerOrder: layerOrder ?? this.layerOrder,
      isSelected: isSelected ?? this.isSelected,
      isLocked: isLocked ?? this.isLocked,
      content: content ?? this.content,
      fontSize: fontSize ?? this.fontSize,
      fontWidth: fontWidth ?? this.fontWidth,
      fontName: fontName ?? this.fontName,
      reversePrint: reversePrint ?? this.reversePrint,
      useFieldBlock: useFieldBlock ?? this.useFieldBlock,
      fieldBlockWidth: fieldBlockWidth ?? this.fieldBlockWidth,
      fieldBlockMaxLines: fieldBlockMaxLines ?? this.fieldBlockMaxLines,
      fieldBlockJustification:
          fieldBlockJustification ?? this.fieldBlockJustification,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': 'text',
    'id': id,
    'x': x,
    'y': y,
    'width': width,
    'height': height,
    'rotation': rotation.degrees,
    'layerOrder': layerOrder,
    'content': content,
    'fontSize': fontSize,
    'fontWidth': fontWidth,
    'fontName': fontName,
    'reversePrint': reversePrint,
    'useFieldBlock': useFieldBlock,
    'fieldBlockWidth': fieldBlockWidth,
    'fieldBlockMaxLines': fieldBlockMaxLines,
    'fieldBlockJustification': fieldBlockJustification,
  };

  factory TextElement.fromJson(Map<String, dynamic> json) {
    return TextElement(
      id: json['id'] as String,
      x: json['x'] as int,
      y: json['y'] as int,
      width: json['width'] as int? ?? 200,
      height: json['height'] as int? ?? 50,
      rotation: ElementRotation.fromDegrees(json['rotation'] as int? ?? 0),
      layerOrder: json['layerOrder'] as int? ?? 0,
      content: json['content'] as String? ?? 'Text',
      fontSize: json['fontSize'] as int? ?? 30,
      fontWidth: json['fontWidth'] as int? ?? 0,
      fontName: json['fontName'] as String? ?? '0',
      reversePrint: json['reversePrint'] as bool? ?? false,
      useFieldBlock: json['useFieldBlock'] as bool? ?? false,
      fieldBlockWidth: json['fieldBlockWidth'] as int? ?? 200,
      fieldBlockMaxLines: json['fieldBlockMaxLines'] as int? ?? 1,
      fieldBlockJustification:
          json['fieldBlockJustification'] as String? ?? 'L',
    );
  }

  @override
  String generateZPL() {
    final buffer = StringBuffer();
    buffer.writeln('^FO$x,$y');

    if (reversePrint) {
      buffer.writeln('^FR');
    }

    // Font command with rotation
    final actualFontWidth = fontWidth > 0 ? fontWidth : fontSize;
    buffer.writeln('^A$fontName${rotation.zplCode},$fontSize,$actualFontWidth');

    if (useFieldBlock) {
      buffer.writeln(
        '^FB$fieldBlockWidth,$fieldBlockMaxLines,0,$fieldBlockJustification',
      );
    }

    buffer.writeln('^FD$content^FS');
    return buffer.toString();
  }
}

/// Barcode element
class BarcodeElement extends LabelElement {
  String data;
  BarcodeType barcodeType;
  int barcodeHeight;
  bool showText;
  int moduleWidth;
  int wideBarRatio;

  BarcodeElement({
    required super.id,
    required super.x,
    required super.y,
    super.width = 200,
    super.height = 100,
    super.rotation,
    super.layerOrder,
    super.isSelected,
    super.isLocked,
    this.data = '123456789',
    this.barcodeType = BarcodeType.code128,
    this.barcodeHeight = 100,
    this.showText = true,
    this.moduleWidth = 2,
    this.wideBarRatio = 3,
  });

  @override
  ElementType get type => ElementType.barcode;

  @override
  String get displayName => 'Barcode: $data';

  @override
  BarcodeElement copyWith({
    String? id,
    int? x,
    int? y,
    int? width,
    int? height,
    ElementRotation? rotation,
    int? layerOrder,
    bool? isSelected,
    bool? isLocked,
    String? data,
    BarcodeType? barcodeType,
    int? barcodeHeight,
    bool? showText,
    int? moduleWidth,
    int? wideBarRatio,
  }) {
    return BarcodeElement(
      id: id ?? this.id,
      x: x ?? this.x,
      y: y ?? this.y,
      width: width ?? this.width,
      height: height ?? this.height,
      rotation: rotation ?? this.rotation,
      layerOrder: layerOrder ?? this.layerOrder,
      isSelected: isSelected ?? this.isSelected,
      isLocked: isLocked ?? this.isLocked,
      data: data ?? this.data,
      barcodeType: barcodeType ?? this.barcodeType,
      barcodeHeight: barcodeHeight ?? this.barcodeHeight,
      showText: showText ?? this.showText,
      moduleWidth: moduleWidth ?? this.moduleWidth,
      wideBarRatio: wideBarRatio ?? this.wideBarRatio,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': 'barcode',
    'id': id,
    'x': x,
    'y': y,
    'width': width,
    'height': height,
    'rotation': rotation.degrees,
    'layerOrder': layerOrder,
    'data': data,
    'barcodeType': barcodeType.name,
    'barcodeHeight': barcodeHeight,
    'showText': showText,
    'moduleWidth': moduleWidth,
    'wideBarRatio': wideBarRatio,
  };

  factory BarcodeElement.fromJson(Map<String, dynamic> json) {
    return BarcodeElement(
      id: json['id'] as String,
      x: json['x'] as int,
      y: json['y'] as int,
      width: json['width'] as int? ?? 200,
      height: json['height'] as int? ?? 100,
      rotation: ElementRotation.fromDegrees(json['rotation'] as int? ?? 0),
      layerOrder: json['layerOrder'] as int? ?? 0,
      data: json['data'] as String? ?? '123456789',
      barcodeType: BarcodeType.values.firstWhere(
        (b) => b.name == json['barcodeType'],
        orElse: () => BarcodeType.code128,
      ),
      barcodeHeight: json['barcodeHeight'] as int? ?? 100,
      showText: json['showText'] as bool? ?? true,
      moduleWidth: json['moduleWidth'] as int? ?? 2,
      wideBarRatio: json['wideBarRatio'] as int? ?? 3,
    );
  }

  @override
  String generateZPL() {
    final buffer = StringBuffer();
    final showTextCode = showText ? 'Y' : 'N';

    // Barcode default settings
    buffer.writeln('^BY$moduleWidth,$wideBarRatio,$barcodeHeight');
    buffer.writeln('^FO$x,$y');

    switch (barcodeType) {
      case BarcodeType.code128:
        buffer.writeln(
          '^BC${rotation.zplCode},$barcodeHeight,$showTextCode,N,N',
        );
        break;
      case BarcodeType.code39:
        buffer.writeln(
          '^B3${rotation.zplCode},N,$barcodeHeight,$showTextCode,N',
        );
        break;
      case BarcodeType.ean13:
        buffer.writeln('^BE${rotation.zplCode},$barcodeHeight,$showTextCode,N');
        break;
    }

    buffer.writeln('^FD$data^FS');
    return buffer.toString();
  }
}

/// QR Code element
class QRCodeElement extends LabelElement {
  String data;
  int magnification;
  QRErrorCorrection errorCorrection;
  int model; // 1 or 2

  QRCodeElement({
    required super.id,
    required super.x,
    required super.y,
    super.width = 150,
    super.height = 150,
    super.rotation,
    super.layerOrder,
    super.isSelected,
    super.isLocked,
    this.data = 'QR Data',
    this.magnification = 6,
    this.errorCorrection = QRErrorCorrection.m,
    this.model = 2,
  });

  @override
  ElementType get type => ElementType.qrCode;

  @override
  String get displayName => 'QR Code: $data';

  @override
  QRCodeElement copyWith({
    String? id,
    int? x,
    int? y,
    int? width,
    int? height,
    ElementRotation? rotation,
    int? layerOrder,
    bool? isSelected,
    bool? isLocked,
    String? data,
    int? magnification,
    QRErrorCorrection? errorCorrection,
    int? model,
  }) {
    return QRCodeElement(
      id: id ?? this.id,
      x: x ?? this.x,
      y: y ?? this.y,
      width: width ?? this.width,
      height: height ?? this.height,
      rotation: rotation ?? this.rotation,
      layerOrder: layerOrder ?? this.layerOrder,
      isSelected: isSelected ?? this.isSelected,
      isLocked: isLocked ?? this.isLocked,
      data: data ?? this.data,
      magnification: magnification ?? this.magnification,
      errorCorrection: errorCorrection ?? this.errorCorrection,
      model: model ?? this.model,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': 'qrCode',
    'id': id,
    'x': x,
    'y': y,
    'width': width,
    'height': height,
    'rotation': rotation.degrees,
    'layerOrder': layerOrder,
    'data': data,
    'magnification': magnification,
    'errorCorrection': errorCorrection.name,
    'model': model,
  };

  factory QRCodeElement.fromJson(Map<String, dynamic> json) {
    return QRCodeElement(
      id: json['id'] as String,
      x: json['x'] as int,
      y: json['y'] as int,
      width: json['width'] as int? ?? 150,
      height: json['height'] as int? ?? 150,
      rotation: ElementRotation.fromDegrees(json['rotation'] as int? ?? 0),
      layerOrder: json['layerOrder'] as int? ?? 0,
      data: json['data'] as String? ?? 'QR Data',
      magnification: json['magnification'] as int? ?? 6,
      errorCorrection: QRErrorCorrection.values.firstWhere(
        (e) => e.name == json['errorCorrection'],
        orElse: () => QRErrorCorrection.m,
      ),
      model: json['model'] as int? ?? 2,
    );
  }

  @override
  String generateZPL() {
    final buffer = StringBuffer();
    buffer.writeln('^FO$x,$y');
    // ^BQ: QR Code - N=Normal, model, magnification
    buffer.writeln('^BQ${rotation.zplCode},$model,$magnification');
    // QR data format: error correction level, then data
    buffer.writeln('^FD${errorCorrection.zplCode}A,$data^FS');
    return buffer.toString();
  }
}

/// Image element for ^GFA graphics
class ImageElement extends LabelElement {
  Uint8List? imageData;
  String? base64Data;
  int imageWidth; // Width in bytes for ZPL
  int imageHeight; // Height in rows for ZPL
  String? zplHexData; // Pre-computed ZPL hex data

  ImageElement({
    required super.id,
    required super.x,
    required super.y,
    super.width = 100,
    super.height = 100,
    super.rotation,
    super.layerOrder,
    super.isSelected,
    super.isLocked,
    this.imageData,
    this.base64Data,
    this.imageWidth = 0,
    this.imageHeight = 0,
    this.zplHexData,
  });

  @override
  ElementType get type => ElementType.image;

  @override
  String get displayName => 'Image';

  @override
  ImageElement copyWith({
    String? id,
    int? x,
    int? y,
    int? width,
    int? height,
    ElementRotation? rotation,
    int? layerOrder,
    bool? isSelected,
    bool? isLocked,
    Uint8List? imageData,
    String? base64Data,
    int? imageWidth,
    int? imageHeight,
    String? zplHexData,
  }) {
    return ImageElement(
      id: id ?? this.id,
      x: x ?? this.x,
      y: y ?? this.y,
      width: width ?? this.width,
      height: height ?? this.height,
      rotation: rotation ?? this.rotation,
      layerOrder: layerOrder ?? this.layerOrder,
      isSelected: isSelected ?? this.isSelected,
      isLocked: isLocked ?? this.isLocked,
      imageData: imageData ?? this.imageData,
      base64Data: base64Data ?? this.base64Data,
      imageWidth: imageWidth ?? this.imageWidth,
      imageHeight: imageHeight ?? this.imageHeight,
      zplHexData: zplHexData ?? this.zplHexData,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': 'image',
    'id': id,
    'x': x,
    'y': y,
    'width': width,
    'height': height,
    'rotation': rotation.degrees,
    'layerOrder': layerOrder,
    'base64Data': base64Data,
    'imageWidth': imageWidth,
    'imageHeight': imageHeight,
    'zplHexData': zplHexData,
  };

  factory ImageElement.fromJson(Map<String, dynamic> json) {
    return ImageElement(
      id: json['id'] as String,
      x: json['x'] as int,
      y: json['y'] as int,
      width: json['width'] as int? ?? 100,
      height: json['height'] as int? ?? 100,
      rotation: ElementRotation.fromDegrees(json['rotation'] as int? ?? 0),
      layerOrder: json['layerOrder'] as int? ?? 0,
      base64Data: json['base64Data'] as String?,
      imageWidth: json['imageWidth'] as int? ?? 0,
      imageHeight: json['imageHeight'] as int? ?? 0,
      zplHexData: json['zplHexData'] as String?,
    );
  }

  @override
  String generateZPL() {
    if (zplHexData == null || zplHexData!.isEmpty) {
      return ''; // No image data
    }

    final buffer = StringBuffer();
    buffer.writeln('^FO$x,$y');
    // ^GFA: Graphic Field - A=ASCII hex, total bytes, bytes per row, rows, data
    final totalBytes = imageWidth * imageHeight;
    buffer.writeln('^GFA,$totalBytes,$totalBytes,$imageWidth,');
    buffer.writeln(zplHexData);
    buffer.writeln('^FS');
    return buffer.toString();
  }
}

/// Line element
class LineElement extends LabelElement {
  int thickness;
  bool isHorizontal;

  LineElement({
    required super.id,
    required super.x,
    required super.y,
    super.width = 200,
    super.height = 3,
    super.rotation,
    super.layerOrder,
    super.isSelected,
    super.isLocked,
    this.thickness = 3,
    this.isHorizontal = true,
  });

  @override
  ElementType get type => ElementType.line;

  @override
  String get displayName => 'Line';

  @override
  LineElement copyWith({
    String? id,
    int? x,
    int? y,
    int? width,
    int? height,
    ElementRotation? rotation,
    int? layerOrder,
    bool? isSelected,
    bool? isLocked,
    int? thickness,
    bool? isHorizontal,
  }) {
    return LineElement(
      id: id ?? this.id,
      x: x ?? this.x,
      y: y ?? this.y,
      width: width ?? this.width,
      height: height ?? this.height,
      rotation: rotation ?? this.rotation,
      layerOrder: layerOrder ?? this.layerOrder,
      isSelected: isSelected ?? this.isSelected,
      isLocked: isLocked ?? this.isLocked,
      thickness: thickness ?? this.thickness,
      isHorizontal: isHorizontal ?? this.isHorizontal,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': 'line',
    'id': id,
    'x': x,
    'y': y,
    'width': width,
    'height': height,
    'rotation': rotation.degrees,
    'layerOrder': layerOrder,
    'thickness': thickness,
    'isHorizontal': isHorizontal,
  };

  factory LineElement.fromJson(Map<String, dynamic> json) {
    return LineElement(
      id: json['id'] as String,
      x: json['x'] as int,
      y: json['y'] as int,
      width: json['width'] as int? ?? 200,
      height: json['height'] as int? ?? 3,
      rotation: ElementRotation.fromDegrees(json['rotation'] as int? ?? 0),
      layerOrder: json['layerOrder'] as int? ?? 0,
      thickness: json['thickness'] as int? ?? 3,
      isHorizontal: json['isHorizontal'] as bool? ?? true,
    );
  }

  @override
  String generateZPL() {
    final buffer = StringBuffer();
    buffer.writeln('^FO$x,$y');
    if (isHorizontal) {
      // Horizontal line using graphic box
      buffer.writeln('^GB$width,$thickness,$thickness^FS');
    } else {
      // Vertical line
      buffer.writeln('^GB$thickness,$height,$thickness^FS');
    }
    return buffer.toString();
  }
}

/// Rectangle element
class RectangleElement extends LabelElement {
  int borderThickness;
  bool filled;
  int cornerRadius;

  RectangleElement({
    required super.id,
    required super.x,
    required super.y,
    super.width = 100,
    super.height = 100,
    super.rotation,
    super.layerOrder,
    super.isSelected,
    super.isLocked,
    this.borderThickness = 3,
    this.filled = false,
    this.cornerRadius = 0,
  });

  @override
  ElementType get type => ElementType.rectangle;

  @override
  String get displayName => 'Rectangle';

  @override
  RectangleElement copyWith({
    String? id,
    int? x,
    int? y,
    int? width,
    int? height,
    ElementRotation? rotation,
    int? layerOrder,
    bool? isSelected,
    bool? isLocked,
    int? borderThickness,
    bool? filled,
    int? cornerRadius,
  }) {
    return RectangleElement(
      id: id ?? this.id,
      x: x ?? this.x,
      y: y ?? this.y,
      width: width ?? this.width,
      height: height ?? this.height,
      rotation: rotation ?? this.rotation,
      layerOrder: layerOrder ?? this.layerOrder,
      isSelected: isSelected ?? this.isSelected,
      isLocked: isLocked ?? this.isLocked,
      borderThickness: borderThickness ?? this.borderThickness,
      filled: filled ?? this.filled,
      cornerRadius: cornerRadius ?? this.cornerRadius,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': 'rectangle',
    'id': id,
    'x': x,
    'y': y,
    'width': width,
    'height': height,
    'rotation': rotation.degrees,
    'layerOrder': layerOrder,
    'borderThickness': borderThickness,
    'filled': filled,
    'cornerRadius': cornerRadius,
  };

  factory RectangleElement.fromJson(Map<String, dynamic> json) {
    return RectangleElement(
      id: json['id'] as String,
      x: json['x'] as int,
      y: json['y'] as int,
      width: json['width'] as int? ?? 100,
      height: json['height'] as int? ?? 100,
      rotation: ElementRotation.fromDegrees(json['rotation'] as int? ?? 0),
      layerOrder: json['layerOrder'] as int? ?? 0,
      borderThickness: json['borderThickness'] as int? ?? 3,
      filled: json['filled'] as bool? ?? false,
      cornerRadius: json['cornerRadius'] as int? ?? 0,
    );
  }

  @override
  String generateZPL() {
    final buffer = StringBuffer();
    buffer.writeln('^FO$x,$y');
    // ^GB: Graphic Box - width, height, thickness, color(B/W), corner radius
    final color = filled ? 'B' : 'W';
    final thickness = filled ? width : borderThickness;
    buffer.writeln('^GB$width,$height,$thickness,$color,$cornerRadius^FS');
    return buffer.toString();
  }
}

/// Factory to create elements from JSON
LabelElement elementFromJson(Map<String, dynamic> json) {
  final type = json['type'] as String;
  switch (type) {
    case 'text':
      return TextElement.fromJson(json);
    case 'barcode':
      return BarcodeElement.fromJson(json);
    case 'qrCode':
      return QRCodeElement.fromJson(json);
    case 'image':
      return ImageElement.fromJson(json);
    case 'line':
      return LineElement.fromJson(json);
    case 'rectangle':
      return RectangleElement.fromJson(json);
    default:
      throw ArgumentError('Unknown element type: $type');
  }
}
