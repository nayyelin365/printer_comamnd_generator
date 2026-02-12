// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:zebra_label_template_creator/main.dart';

void main() {
  testWidgets('App loads and shows canvas setup screen', (
    WidgetTester tester,
  ) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const ZPLLabelDesignerApp());

    // Verify that the canvas setup screen is displayed
    expect(find.text('ZPL Label Designer'), findsOneWidget);
    expect(find.text('Label Configuration'), findsOneWidget);
    expect(find.text('Measurement Unit'), findsOneWidget);
    expect(find.text('Label Dimensions'), findsOneWidget);
    expect(find.text('Printer DPI'), findsOneWidget);
  });
}
