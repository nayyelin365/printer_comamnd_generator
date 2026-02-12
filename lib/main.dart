import 'package:flutter/material.dart';

import 'screens/projects_home_screen.dart';

void main() {
  runApp(const ZPLLabelDesignerApp());
}

/// ZPL Label Designer & Command Generator
///
/// A cross-platform Flutter app for designing Zebra labels and generating ZPL commands.
///
/// Features:
/// - Configure label dimensions (width, height, DPI, units)
/// - Visual drag-and-drop label editor
/// - Add text, barcodes, QR codes, images, lines, and rectangles
/// - Generate real ZPL commands from element data (not screenshot-based)
/// - Save/load projects as JSON
/// - Export ZPL to clipboard or file
class ZPLLabelDesignerApp extends StatelessWidget {
  const ZPLLabelDesignerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ZPL Label Designer',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(centerTitle: true, elevation: 2),
        cardTheme: CardThemeData(
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          filled: true,
          fillColor: Colors.grey.shade50,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      ),
      home: const ProjectsHomeScreen(),
    );
  }
}
