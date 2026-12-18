import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:trekguard_ai/main.dart';

void main() {
  testWidgets('Launches with the app theme and reaches the AI shortcut', (tester) async {
    await tester.pumpWidget(const TrekGuardApp());

    expect(find.byType(MaterialApp), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('AI'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
