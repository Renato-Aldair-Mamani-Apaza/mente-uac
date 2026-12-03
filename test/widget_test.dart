import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:psicologia_uac/main.dart';

void main() {
  testWidgets('Carga inicial de MenteUAC', (WidgetTester tester) async {
    await tester.pumpWidget(
      const AppRoot(modoInicial: ThemeMode.light),
    );

    expect(find.text('MenteUAC • Bienestar'), findsOneWidget);
  });
}