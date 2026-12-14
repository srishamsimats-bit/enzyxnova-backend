import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:enzyxnova/main.dart';

void main() {
  testWidgets('EnzyXNova app starts successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const EnzyXNovaApp());

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
