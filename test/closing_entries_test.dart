// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_calculator/domain/entities/shift.dart';
import 'package:smart_calculator/l10n/app_localizations.dart';
import 'package:smart_calculator/presentation/app_theme.dart';
import 'package:smart_calculator/presentation/widgets/closing_entries.dart';
import 'package:smart_calculator/presentation/widgets/closing_share_card.dart';

void main() {
  LedgerEntry entry(int id, EntryKind kind, int amount, String note) =>
      LedgerEntry(
        id: id,
        kind: kind,
        amount: amount,
        note: note,
        createdAt: DateTime(2026, 1, 1, 10 + id),
      );

  ShiftSnapshot closing(List<LedgerEntry> entries) => CurrentShift(
        openingFloat: 50000,
        coins: 55500,
        noteCounts: const <int, int>{},
        entries: entries,
      ).toSnapshot(id: 9, createdAt: DateTime(2026, 1, 2, 19, 30));

  final List<LedgerEntry> movimientos = <LedgerEntry>[
    entry(1, EntryKind.sale, 5000, 'Mostrador'),
    entry(2, EntryKind.sale, 3000, ''),
    entry(3, EntryKind.purchase, 2500, 'Bolsas'),
  ];

  Future<void> pump(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('el detalle se despliega con cada venta y compra',
      (tester) async {
    await pump(tester, ClosingDetailTile(snapshot: closing(movimientos)));
    expect(find.text('Ver detalle (3)'), findsOneWidget);
    expect(find.text('• Mostrador'), findsNothing);

    await tester.tap(find.text('Ver detalle (3)'));
    await tester.pumpAndSettle();
    expect(find.text('• Mostrador'), findsOneWidget);
    expect(find.text('• Venta rápida'), findsOneWidget);
    expect(find.text('• Bolsas'), findsOneWidget);
    expect(find.textContaining('5.000'), findsOneWidget);
    expect(find.textContaining('2.500'), findsOneWidget);
  });

  testWidgets('cierre viejo sin movimientos no muestra detalle',
      (tester) async {
    await pump(
      tester,
      ClosingDetailTile(snapshot: closing(const <LedgerEntry>[])),
    );
    expect(find.byType(ExpansionTile), findsNothing);
  });

  testWidgets('la imagen compartida lista cada movimiento', (tester) async {
    await pump(tester, ClosingShareCard(snapshot: closing(movimientos)));
    expect(find.text('• Mostrador'), findsOneWidget);
    expect(find.text('• Venta rápida'), findsOneWidget);
    expect(find.text('• Bolsas'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('el detalle sobrevive a guardar y volver a leer el cierre', () {
    final ShiftSnapshot leido =
        ShiftSnapshot.fromJson(closing(movimientos).toJson());
    expect(leido.entries.map((LedgerEntry e) => e.amount), <int>[
      5000,
      3000,
      2500,
    ]);
  });
}
