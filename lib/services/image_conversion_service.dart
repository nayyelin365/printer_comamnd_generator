import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Service for converting images to ZPL ^GFA format
class ImageConversionService {
  /// Convert image bytes to monochrome ZPL hex data
  /// Returns a map with 'hexData', 'bytesPerRow', and 'rows'
  Future<Map<String, dynamic>?> convertToZPLGraphic(
    Uint8List imageBytes, {
    int targetWidth = 0,
    int targetHeight = 0,
    int threshold = 128,
  }) async {
    try {
      // Decode the image
      final codec = await ui.instantiateImageCodec(imageBytes);
      final frame = await codec.getNextFrame();
      final image = frame.image;

      // Calculate target dimensions
      final srcWidth = image.width;
      final srcHeight = image.height;

      int width = targetWidth > 0 ? targetWidth : srcWidth;
      int height = targetHeight > 0 ? targetHeight : srcHeight;

      // Maintain aspect ratio if only one dimension specified
      if (targetWidth > 0 && targetHeight == 0) {
        height = (srcHeight * targetWidth / srcWidth).round();
      } else if (targetHeight > 0 && targetWidth == 0) {
        width = (srcWidth * targetHeight / srcHeight).round();
      }

      // Get pixel data
      final byteData = await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      if (byteData == null) return null;

      final pixels = byteData.buffer.asUint8List();

      // Create monochrome bitmap
      // ZPL requires width to be a multiple of 8 bits (1 byte)
      final bytesPerRow = (width + 7) ~/ 8;
      final totalBytes = bytesPerRow * height;
      final bitmap = Uint8List(totalBytes);

      // Convert to monochrome
      for (int y = 0; y < height; y++) {
        for (int x = 0; x < width; x++) {
          // Map target coordinates to source coordinates
          final srcX = (x * srcWidth / width).floor();
          final srcY = (y * srcHeight / height).floor();
          final srcIndex = (srcY * srcWidth + srcX) * 4;

          if (srcIndex + 3 < pixels.length) {
            final r = pixels[srcIndex];
            final g = pixels[srcIndex + 1];
            final b = pixels[srcIndex + 2];
            final a = pixels[srcIndex + 3];

            // Convert to grayscale
            final gray = (0.299 * r + 0.587 * g + 0.114 * b).round();

            // Apply threshold (considering alpha)
            final isBlack = a > 128 && gray < threshold;

            if (isBlack) {
              // Set bit in bitmap (1 = black in ZPL)
              final byteIndex = y * bytesPerRow + (x ~/ 8);
              final bitIndex = 7 - (x % 8);
              bitmap[byteIndex] |= (1 << bitIndex);
            }
          }
        }
      }

      // Convert to hex string
      final hexBuffer = StringBuffer();
      for (int i = 0; i < bitmap.length; i++) {
        hexBuffer.write(
          bitmap[i].toRadixString(16).padLeft(2, '0').toUpperCase(),
        );
        // Add newline every row for readability
        if ((i + 1) % bytesPerRow == 0) {
          hexBuffer.writeln();
        }
      }

      return {
        'hexData': hexBuffer.toString(),
        'bytesPerRow': bytesPerRow,
        'rows': height,
        'width': width,
        'height': height,
      };
    } catch (e) {
      debugPrint('Error converting image: $e');
      return null;
    }
  }

  /// Convert image to ZPL with compression (Z64 encoding)
  Future<Map<String, dynamic>?> convertToZPLGraphicCompressed(
    Uint8List imageBytes, {
    int targetWidth = 0,
    int targetHeight = 0,
    int threshold = 128,
  }) async {
    // First get the uncompressed data
    final result = await convertToZPLGraphic(
      imageBytes,
      targetWidth: targetWidth,
      targetHeight: targetHeight,
      threshold: threshold,
    );

    if (result == null) return null;

    // Apply simple run-length compression
    final hexData = result['hexData'] as String;
    final compressed = _compressZPLData(hexData.replaceAll('\n', ''));

    return {...result, 'compressedHexData': compressed};
  }

  /// Simple ZPL compression (similar to ASCII compression)
  String _compressZPLData(String hexData) {
    if (hexData.isEmpty) return hexData;

    final buffer = StringBuffer();
    int i = 0;

    while (i < hexData.length) {
      final char = hexData[i];
      int count = 1;

      // Count consecutive same characters
      while (i + count < hexData.length &&
          hexData[i + count] == char &&
          count < 419) {
        count++;
      }

      if (count >= 4) {
        // Use ZPL compression codes
        buffer.write(_getCompressionCode(count));
        buffer.write(char);
      } else {
        for (int j = 0; j < count; j++) {
          buffer.write(char);
        }
      }

      i += count;
    }

    return buffer.toString();
  }

  /// Get ZPL compression code for a count
  String _getCompressionCode(int count) {
    // ZPL uses specific characters for repeat counts
    // G-Y for 1-19 repeats
    // g-z for 20-39 repeats (times 20)
    if (count <= 0) return '';

    final buffer = StringBuffer();

    while (count > 0) {
      if (count >= 400) {
        buffer.write('z'); // 400
        count -= 400;
      } else if (count >= 380) {
        buffer.write('y'); // 380
        count -= 380;
      } else if (count >= 360) {
        buffer.write('x'); // 360
        count -= 360;
      } else if (count >= 340) {
        buffer.write('w'); // 340
        count -= 340;
      } else if (count >= 320) {
        buffer.write('v'); // 320
        count -= 320;
      } else if (count >= 300) {
        buffer.write('u'); // 300
        count -= 300;
      } else if (count >= 280) {
        buffer.write('t'); // 280
        count -= 280;
      } else if (count >= 260) {
        buffer.write('s'); // 260
        count -= 260;
      } else if (count >= 240) {
        buffer.write('r'); // 240
        count -= 240;
      } else if (count >= 220) {
        buffer.write('q'); // 220
        count -= 220;
      } else if (count >= 200) {
        buffer.write('p'); // 200
        count -= 200;
      } else if (count >= 180) {
        buffer.write('o'); // 180
        count -= 180;
      } else if (count >= 160) {
        buffer.write('n'); // 160
        count -= 160;
      } else if (count >= 140) {
        buffer.write('m'); // 140
        count -= 140;
      } else if (count >= 120) {
        buffer.write('l'); // 120
        count -= 120;
      } else if (count >= 100) {
        buffer.write('k'); // 100
        count -= 100;
      } else if (count >= 80) {
        buffer.write('j'); // 80
        count -= 80;
      } else if (count >= 60) {
        buffer.write('i'); // 60
        count -= 60;
      } else if (count >= 40) {
        buffer.write('h'); // 40
        count -= 40;
      } else if (count >= 20) {
        buffer.write('g'); // 20
        count -= 20;
      } else if (count >= 19) {
        buffer.write('Y');
        count -= 19;
      } else if (count >= 18) {
        buffer.write('X');
        count -= 18;
      } else if (count >= 17) {
        buffer.write('W');
        count -= 17;
      } else if (count >= 16) {
        buffer.write('V');
        count -= 16;
      } else if (count >= 15) {
        buffer.write('U');
        count -= 15;
      } else if (count >= 14) {
        buffer.write('T');
        count -= 14;
      } else if (count >= 13) {
        buffer.write('S');
        count -= 13;
      } else if (count >= 12) {
        buffer.write('R');
        count -= 12;
      } else if (count >= 11) {
        buffer.write('Q');
        count -= 11;
      } else if (count >= 10) {
        buffer.write('P');
        count -= 10;
      } else if (count >= 9) {
        buffer.write('O');
        count -= 9;
      } else if (count >= 8) {
        buffer.write('N');
        count -= 8;
      } else if (count >= 7) {
        buffer.write('M');
        count -= 7;
      } else if (count >= 6) {
        buffer.write('L');
        count -= 6;
      } else if (count >= 5) {
        buffer.write('K');
        count -= 5;
      } else if (count >= 4) {
        buffer.write('J');
        count -= 4;
      } else if (count >= 3) {
        buffer.write('I');
        count -= 3;
      } else if (count >= 2) {
        buffer.write('H');
        count -= 2;
      } else {
        buffer.write('G');
        count -= 1;
      }
    }

    return buffer.toString();
  }

  /// Generate a preview image from monochrome bitmap data
  Future<ui.Image?> generatePreviewFromHex(
    String hexData,
    int width,
    int height,
  ) async {
    try {
      final bytesPerRow = (width + 7) ~/ 8;
      final hexClean = hexData.replaceAll(RegExp(r'\s'), '');

      if (hexClean.length < bytesPerRow * height * 2) {
        return null;
      }

      // Create RGBA buffer
      final rgba = Uint8List(width * height * 4);

      for (int y = 0; y < height; y++) {
        for (int x = 0; x < width; x++) {
          final byteIndex = y * bytesPerRow + (x ~/ 8);
          final bitIndex = 7 - (x % 8);

          final hexIndex = byteIndex * 2;
          final byteValue = int.parse(
            hexClean.substring(hexIndex, hexIndex + 2),
            radix: 16,
          );

          final isBlack = (byteValue >> bitIndex) & 1 == 1;

          final pixelIndex = (y * width + x) * 4;
          rgba[pixelIndex] = isBlack ? 0 : 255; // R
          rgba[pixelIndex + 1] = isBlack ? 0 : 255; // G
          rgba[pixelIndex + 2] = isBlack ? 0 : 255; // B
          rgba[pixelIndex + 3] = 255; // A
        }
      }

      final completer = <ui.Image>[];
      ui.decodeImageFromPixels(
        rgba,
        width,
        height,
        ui.PixelFormat.rgba8888,
        (image) => completer.add(image),
      );

      // Wait for decode
      await Future.delayed(const Duration(milliseconds: 100));
      return completer.isNotEmpty ? completer.first : null;
    } catch (e) {
      debugPrint('Error generating preview: $e');
      return null;
    }
  }
}
