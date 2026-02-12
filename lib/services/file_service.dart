import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

/// Service for file operations (save, load, export)
class FileService {
  static const String _projectsKey = 'saved_projects';
  static const String _projectPrefix = 'project_';

  /// Get SharedPreferences instance
  Future<SharedPreferences> _getPrefs() async {
    return await SharedPreferences.getInstance();
  }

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

  /// Save project locally with project name
  Future<bool> saveProjectLocally(LabelProject project) async {
    try {
      final prefs = await _getPrefs();
      final projectJson = projectToJson(project);
      final projectKey = '$_projectPrefix${project.name}';

      // Save project data
      await prefs.setString(projectKey, projectJson);

      // Update project list
      List<String> projects = prefs.getStringList(_projectsKey) ?? [];
      if (!projects.contains(project.name)) {
        projects.add(project.name);
      }
      await prefs.setStringList(_projectsKey, projects);

      debugPrint('Project "${project.name}" saved locally');
      return true;
    } catch (e) {
      debugPrint('Error saving project locally: $e');
      return false;
    }
  }

  /// Load project by name
  Future<LabelProject?> loadProjectByName(String projectName) async {
    try {
      final prefs = await _getPrefs();
      final projectKey = '$_projectPrefix$projectName';
      final projectJson = prefs.getString(projectKey);

      if (projectJson == null) {
        debugPrint('Project "$projectName" not found');
        return null;
      }

      return projectFromJson(projectJson);
    } catch (e) {
      debugPrint('Error loading project: $e');
      return null;
    }
  }

  /// Get all saved project names
  Future<List<String>> getAllProjectNames() async {
    try {
      final prefs = await _getPrefs();
      return prefs.getStringList(_projectsKey) ?? [];
    } catch (e) {
      debugPrint('Error getting project names: $e');
      return [];
    }
  }

  /// Delete project by name
  Future<bool> deleteProject(String projectName) async {
    try {
      final prefs = await _getPrefs();
      final projectKey = '$_projectPrefix$projectName';

      // Delete project data
      await prefs.remove(projectKey);

      // Update project list
      List<String> projects = prefs.getStringList(_projectsKey) ?? [];
      projects.removeWhere((p) => p == projectName);
      await prefs.setStringList(_projectsKey, projects);

      debugPrint('Project "$projectName" deleted');
      return true;
    } catch (e) {
      debugPrint('Error deleting project: $e');
      return false;
    }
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
