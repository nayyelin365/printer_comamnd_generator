import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/models.dart';

/// Service for file operations (save, load, export)
class FileService {
  /// Save project to JSON string
  String projectToJson(LabelProject project) {
    return const JsonEncoder.withIndent('  ').convert(project.toJson());
  }

  /// Load project from JSON string
  LabelProject? projectFromJson(String jsonString) {
    try {
      final json = jsonDecode(jsonString) as Map<String, dynamic>;
      return LabelProject.fromJson(json);
    } catch (e) {
      debugPrint('Error parsing project JSON: $e');
      return null;
    }
  }

  /// Copy text to clipboard
  Future<void> copyToClipboard(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
  }

  /// Get text from clipboard
  Future<String?> getFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    return data?.text;
  }

  /// Save file (desktop only)
  Future<bool> saveFile({
    required String content,
    required String fileName,
    required String directory,
  }) async {
    if (kIsWeb) {
      // Web doesn't support direct file system access
      debugPrint('File saving not supported on web');
      return false;
    }

    try {
      final file = File('$directory/$fileName');
      await file.writeAsString(content);
      return true;
    } catch (e) {
      debugPrint('Error saving file: $e');
      return false;
    }
  }

  /// Read file (desktop only)
  Future<String?> readFile(String path) async {
    if (kIsWeb) {
      debugPrint('File reading not supported on web');
      return null;
    }

    try {
      final file = File(path);
      if (await file.exists()) {
        return await file.readAsString();
      }
      return null;
    } catch (e) {
      debugPrint('Error reading file: $e');
      return null;
    }
  }

  /// Export ZPL to file
  Future<bool> exportZPL({
    required String zplContent,
    required String fileName,
    required String directory,
  }) async {
    final name = fileName.endsWith('.zpl') ? fileName : '$fileName.zpl';
    return saveFile(content: zplContent, fileName: name, directory: directory);
  }

  /// Export project to JSON file
  Future<bool> exportProject({
    required LabelProject project,
    required String directory,
  }) async {
    final fileName = '${project.name.replaceAll(' ', '_')}.json';
    final content = projectToJson(project);
    return saveFile(content: content, fileName: fileName, directory: directory);
  }
}
