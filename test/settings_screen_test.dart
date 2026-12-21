// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_calculator/presentation/app_theme.dart';
import 'package:smart_calculator/presentation/screens/settings_screen.dart';

void main() {
  Future<int> pumpSettings(WidgetTester tester) async {
    int cleared = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: SettingsScreen(
          currentEntriesCount: 3,
          closingsCount: 2,
          onClearAllData: () async {
            cleared++;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    return cleared;
  }

  testWidgets('muestra conteos y cancelar no borra nada', (tester) async {
    await pumpSettings(tester);
    expect(find.text('Ajustes'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);

    await tester.tap(find.text('Eliminar todo').first);
    await tester.pumpAndSettle();
    expect(find.text('¿Eliminar todos los datos?'), findsOneWidget);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Ajustes'), findsOneWidget);
  });

  testWidgets('confirmar ejecuta el borrado total', (tester) async {
    int cleared = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: SettingsScreen(
          currentEntriesCount: 0,
          closingsCount: 0,
          onClearAllData: () async {
            cleared++;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Eliminar todo').first);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Eliminar todo'),
      ),
    );
    await tester.pumpAndSettle();
    expect(cleared, 1);
  });
}
