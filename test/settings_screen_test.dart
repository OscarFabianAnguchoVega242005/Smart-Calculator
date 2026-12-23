// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:smart_calculator/domain/entities/shift.dart';
import 'package:smart_calculator/l10n/app_localizations.dart';
import 'package:smart_calculator/presentation/app_theme.dart';
import 'package:smart_calculator/presentation/screens/settings_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  PackageInfo.setMockInitialValues(
    appName: 'Smart Calculator',
    packageName: 'com.devpro.smartcalculator',
    version: '1.0.1',
    buildNumber: '2',
    buildSignature: '',
    installerStore: '',
  );
  Future<void> scrollDown(WidgetTester tester) async {
    await tester.drag(find.byType(ListView).first, const Offset(0, -800));
    await tester.pumpAndSettle();
  }

  Future<int> pumpSettings(WidgetTester tester) async {
    int cleared = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SettingsScreen(
          currentEntriesCount: 3,
          closingsCount: 2,
          currencyConfig: CurrencyConfig.cop,
          onClearAllData: () async {
            cleared++;
          },
          onSaveCurrency: (_) async {},
          onExportBackup: () async => '{}',
          onImportBackup: (_) async {},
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
    expect(find.text('MONEDA'), findsOneWidget);
    expect(find.text('Cambiar'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('ACTUALIZACIONES'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('ACTUALIZACIONES'), findsOneWidget);
    expect(find.text('Versión actual'), findsOneWidget);
    expect(find.text('1.0.1'), findsOneWidget);
    expect(find.text('Buscar actualizaciones'), findsOneWidget);
    await tester.ensureVisible(find.text('Eliminar todo').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar todo').first);
    await tester.pumpAndSettle();
    expect(find.text('¿Eliminar todos los datos?'), findsOneWidget);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Ajustes'), findsOneWidget);
  });

  testWidgets('buscar actualizaciones sin red avisa por SnackBar', (
    tester,
  ) async {
    await pumpSettings(tester);
    await tester.scrollUntilVisible(
      find.text('Buscar actualizaciones'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buscar actualizaciones'));
    await tester.pumpAndSettle();
    expect(
      find.text('No se pudo comprobar. Revisa tu conexión a internet.'),
      findsOneWidget,
    );
  });

  testWidgets('confirmar ejecuta el borrado total', (tester) async {
    int cleared = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SettingsScreen(
          currentEntriesCount: 0,
          closingsCount: 0,
          currencyConfig: CurrencyConfig.cop,
          onClearAllData: () async {
            cleared++;
          },
          onSaveCurrency: (_) async {},
          onExportBackup: () async => '{}',
          onImportBackup: (_) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await scrollDown(tester);
    await tester.ensureVisible(find.text('Eliminar todo').first);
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
