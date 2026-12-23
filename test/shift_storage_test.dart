import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:smart_calculator/data/shared_preferences_shift_repository.dart';
import 'package:smart_calculator/domain/entities/shift.dart';
import 'package:smart_calculator/l10n/app_localizations_es.dart';
import 'package:smart_calculator/presentation/formatting.dart';

class _MemoryStore implements KeyValueStore {
  final Map<String, String> data = <String, String>{};

  @override
  Future<String?> getString(String key) async => data[key];

  @override
  Future<void> setString(String key, String value) async {
    data[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    data.remove(key);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting('es_CO');
  });

  group('CurrentShift JSON', () {
    test('round-trip conserva fondo, conteos y movimientos', () {
      final CurrentShift shift = CurrentShift(
        openingFloat: 50000,
        coins: 1500,
        noteCounts: <int, int>{
          2000: 1,
          5000: 2,
          10000: 0,
          20000: 0,
          50000: 1,
          100000: 0,
        },
        entries: <LedgerEntry>[
          LedgerEntry(
            id: 1,
            kind: EntryKind.sale,
            amount: 12000,
            note: 'Venta',
            createdAt: DateTime(2026, 1, 1, 10, 30),
          ),
        ],
      );
      final Map<String, Object?> json = shift.toJson();
      expect(json['version'], shiftStorageVersion);
      final CurrentShift restored = CurrentShift.fromJson(json);
      expect(restored.openingFloat, 50000);
      expect(restored.coins, 1500);
      expect(restored.noteCounts[5000], 2);
      expect(restored.entries.single.amount, 12000);
      expect(restored.entries.single.kind, EntryKind.sale);
    });

    test('versión desconocida es corrupta (FormatException)', () {
      expect(
        () => CurrentShift.fromJson(
          CurrentShift.empty().toJson()..['version'] = 99,
        ),
        throwsFormatException,
      );
    });

    test('entrada individual corrupta se omite sin tumbar el turno', () {
      final Map<String, Object?> json = CurrentShift.empty().toJson();
      json['entries'] = <Object?>[
        <String, Object?>{
          'id': 7,
          'kind': 'sale',
          'amount': 5000,
          'note': 'Ok',
          'createdAt': '2026-01-01T10:00:00.000',
        },
        <String, Object?>{'basura': true},
      ];
      final CurrentShift restored = CurrentShift.fromJson(json);
      expect(restored.entries, hasLength(1));
      expect(restored.entries.single.id, 7);
    });

    test('fondo de apertura por defecto es 0', () {
      expect(CurrentShift.empty().openingFloat, 0);
    });

    test('JSON legacy v1 en COP se lee como unidades menores', () {
      final Map<String, Object?> legacy = <String, Object?>{
        'version': 1,
        'openingFloatCop': 50000,
        'coinsCop': 1500,
        'noteCounts': <String, Object?>{'2000': 3, '50000': 1},
        'entries': <Object?>[
          <String, Object?>{
            'id': 9,
            'kind': 'sale',
            'amountCop': 12000,
            'note': 'Venta legacy',
            'createdAt': '2026-01-01T10:00:00.000',
          },
        ],
      };
      final CurrentShift restored = CurrentShift.fromJson(legacy);
      expect(restored.currency.isoCode, 'COP');
      expect(restored.openingFloat, 50000);
      expect(restored.coins, 1500);
      expect(restored.noteCounts[2000], 3);
      expect(restored.entries.single.amount, 12000);
      expect(restored.sales, 12000);
    });

    test('snapshot legacy v1 cae a moneda COP por defecto', () {
      final ShiftSnapshot snap = ShiftSnapshot.fromJson(<String, Object?>{
        'id': 5,
        'createdAt': '2026-01-01T18:00:00.000',
        'openingFloatCop': 10000,
        'salesCop': 5000,
        'purchasesCop': 0,
        'expectedCop': 15000,
        'countedCop': 15000,
        'varianceCop': 0,
        'noteCounts': <String, Object?>{'10000': 1, '5000': 1},
        'coinsCop': 0,
      });
      expect(snap.currency.isoCode, 'COP');
      expect(snap.expected, 15000);
      expect(snap.noteCounts[10000], 1);
    });
  });

  group('Fórmulas de conciliación (enteros COP)', () {
    test('expected = fondo + ventas - compras; counted y variance', () {
      final CurrentShift shift = CurrentShift(
        openingFloat: 50000,
        coins: 500,
        noteCounts: <int, int>{
          2000: 2,
          5000: 0,
          10000: 0,
          20000: 0,
          50000: 1,
          100000: 0,
        },
        entries: <LedgerEntry>[
          LedgerEntry(
            id: 1,
            kind: EntryKind.sale,
            amount: 12000,
            note: 'Venta',
            createdAt: DateTime(2026, 1, 1),
          ),
          LedgerEntry(
            id: 2,
            kind: EntryKind.purchase,
            amount: 7000,
            note: 'Compra',
            createdAt: DateTime(2026, 1, 1),
          ),
        ],
      );
      expect(shift.sales, 12000);
      expect(shift.purchases, 7000);
      expect(shift.expected, 55000);
      expect(shift.counted, 54500);
      expect(shift.variance, -500);
    });
  });

  group('SharedPreferencesShiftRepository', () {
    late _MemoryStore store;
    late SharedPreferencesShiftRepository repo;

    setUp(() {
      store = _MemoryStore();
      repo = SharedPreferencesShiftRepository(store);
    });

    test('sin datos guardados devuelve turno vacío limpio', () async {
      final result = await repo.loadState();
      expect(result.currentShift.openingFloat, 0);
      expect(result.currentShift.entries, isEmpty);
      expect(result.history, isEmpty);
      expect(result.recoveredFromCorruption, isFalse);
    });

    test('JSON corrupto del turno cae a vacío con marca de recuperación',
        () async {
      store.data[SharedPreferencesShiftRepository.currentShiftKey] =
          '{esto no es json';
      final result = await repo.loadState();
      expect(result.recoveredFromCorruption, isTrue);
      expect(result.currentShift.openingFloat, 0);
      expect(result.currentShift.entries, isEmpty);
    });

    test('JSON corrupto del historial no pierde el turno actual', () async {
      await repo.setOpeningFloat(30000);
      store.data[SharedPreferencesShiftRepository.historyKey] = '###';
      final result = await repo.loadState();
      expect(result.recoveredFromCorruption, isTrue);
      expect(result.currentShift.openingFloat, 30000);
      expect(result.history, isEmpty);
    });

    test('cada mutación persiste de inmediato en la clave versionada',
        () async {
      await repo.setOpeningFloat(40000);
      await repo.setCoins(2500);
      await repo.setNoteCount(50000, 2);
      final LedgerEntry entry = await repo.addEntry(
        kind: EntryKind.sale,
        amount: 15000,
        note: 'Venta mostrador',
      );
      await repo.addEntry(
        kind: EntryKind.purchase,
        amount: 6000,
        note: 'Compra proveedor',
      );

      final String? raw =
          store.data[SharedPreferencesShiftRepository.currentShiftKey];
      expect(raw, isNotNull);
      final Map<String, Object?> decoded =
          jsonDecode(raw!) as Map<String, Object?>;
      expect(decoded['version'], shiftStorageVersion);

      final result = await repo.loadState();
      final CurrentShift shift = result.currentShift;
      expect(shift.openingFloat, 40000);
      // Excluyentes: al contar billetes, el suelto puesto antes queda en 0.
      expect(shift.coins, 0);
      expect(shift.counted, 100000);
      expect(shift.noteCounts[50000], 2);
      expect(shift.sales, 15000);
      expect(shift.purchases, 6000);
      expect(shift.expected, 49000);

      await repo.deleteEntry(entry.id);
      final afterDelete = await repo.loadState();
      expect(afterDelete.currentShift.entries, hasLength(1));
      expect(afterDelete.currentShift.sales, 0);
    });

    test('efectivo suelto y conteo de billetes son excluyentes', () async {
      await repo.setNoteCount(5000, 2);
      await repo.setCoins(2500);
      CurrentShift current = (await repo.loadState()).currentShift;
      expect(current.coins, 2500);
      expect(current.noteCounts[5000], 0);
      expect(current.counted, 2500);

      // Contar un billete vuelve el suelto a cero (no se suman).
      await repo.setNoteCount(5000, 1);
      current = (await repo.loadState()).currentShift;
      expect(current.coins, 0);
      expect(current.counted, 5000);

      // Poner el suelto en cero no borra el conteo.
      await repo.setCoins(0);
      current = (await repo.loadState()).currentShift;
      expect(current.noteCounts[5000], 1);
      expect(current.counted, 5000);
    });

    test('validaciones de escritura lanzan ArgumentError', () async {
      expect(
        () => repo.addEntry(
          kind: EntryKind.sale,
          amount: 0,
          note: 'Inválida',
        ),
        throwsArgumentError,
      );
      expect(() => repo.setOpeningFloat(-1), throwsArgumentError);
      expect(() => repo.setNoteCount(1000, 1), throwsArgumentError);
      expect(
        () => repo.setNoteCount(5000, maxNoteCount + 1),
        throwsArgumentError,
      );
    });

    test('cierre se guarda en historial y reset conserva el historial',
        () async {
      await repo.setOpeningFloat(20000);
      await repo.addEntry(
        kind: EntryKind.sale,
        amount: 10000,
        note: 'Venta',
      );
      final CurrentShift before = (await repo.loadState()).currentShift;
      final ShiftSnapshot snapshot = before.toSnapshot(
        id: 42,
        createdAt: DateTime(2026, 6, 1, 18, 0),
      );
      expect(snapshot.expected, 30000);
      await repo.saveClosing(snapshot);

      final CurrentShift fresh =
          await repo.resetCurrentShift(newOpeningFloat: 30000);
      expect(fresh.openingFloat, 30000);
      expect(fresh.entries, isEmpty);

      final result = await repo.loadState();
      expect(result.history, hasLength(1));
      expect(result.history.single.id, 42);
      expect(result.history.single.sales, 10000);
      expect(
        store.data.containsKey(SharedPreferencesShiftRepository.historyKey),
        isTrue,
      );
    });

    test('deleteClosing elimina solo el cierre indicado y persiste', () async {
      ShiftSnapshot snap(int id) => CurrentShift(
            openingFloat: 10000,
            noteCounts: <int, int>{
              for (final int d in CurrencyConfig.cop.denominations) d: 0,
            },
            entries: const <LedgerEntry>[],
          ).toSnapshot(id: id, createdAt: DateTime(2026, 1, 1));
      await repo.saveClosing(snap(1));
      await repo.saveClosing(snap(2));
      await repo.deleteClosing(1);
      final result = await repo.loadState();
      expect(result.history.map((ShiftSnapshot s) => s.id), <int>[2]);
      // Id inexistente: sin efecto colateral.
      await repo.deleteClosing(99);
      expect((await repo.loadState()).history, hasLength(1));
    });

    test('clearAllData borra turno e historial por completo', () async {
      await repo.setOpeningFloat(50000);
      await repo.addEntry(
        kind: EntryKind.sale,
        amount: 10000,
        note: 'Venta',
      );
      final ShiftSnapshot snap = (await repo.loadState())
          .currentShift
          .toSnapshot(id: 7, createdAt: DateTime(2026, 1, 1));
      await repo.saveClosing(snap);

      await repo.saveCurrencyConfig(CurrencyConfig.usd);

      await repo.clearAllData();

      expect(
        store.data.containsKey(
          SharedPreferencesShiftRepository.currencyConfigKey,
        ),
        isFalse,
      );
      expect(
        store.data.containsKey(
          SharedPreferencesShiftRepository.currentShiftKey,
        ),
        isFalse,
      );
      expect(
        store.data.containsKey(SharedPreferencesShiftRepository.historyKey),
        isFalse,
      );
      final result = await repo.loadState();
      expect(result.currentShift.openingFloat, 0);
      expect(result.currentShift.entries, isEmpty);
      expect(result.history, isEmpty);
      expect(result.recoveredFromCorruption, isFalse);
    });

    test('cambiar de moneda reinicia el turno y conserva el historial',
        () async {
      await repo.setOpeningFloat(50000);
      await repo.addEntry(
        kind: EntryKind.sale,
        amount: 10000,
        note: 'Venta COP',
      );
      final ShiftSnapshot snap = (await repo.loadState())
          .currentShift
          .toSnapshot(id: 11, createdAt: DateTime(2026, 1, 1));
      await repo.saveClosing(snap);

      await repo.saveCurrencyConfig(CurrencyConfig.usd);

      final result = await repo.loadState();
      expect(result.currencyConfig.isoCode, 'USD');
      expect(result.currentShift.currency.isoCode, 'USD');
      expect(result.currentShift.entries, isEmpty);
      expect(result.currentShift.openingFloat, 0);
      expect(result.history, hasLength(1));
      expect(result.history.single.currency.isoCode, 'COP');
    });

    test('editar denominaciones remapea el conteo conservando el turno',
        () async {
      await repo.setOpeningFloat(20000);
      await repo.setNoteCount(2000, 4);
      await repo.setNoteCount(5000, 2);

      final CurrencyConfig edited = CurrencyConfig.cop.copyWith(
        denominations: <int>[2000, 10000],
      );
      await repo.saveCurrencyConfig(edited);

      final result = await repo.loadState();
      expect(result.currentShift.openingFloat, 20000);
      expect(result.currentShift.noteCounts[2000], 4);
      expect(result.currentShift.noteCounts.containsKey(5000), isFalse);
      expect(result.currentShift.noteCounts[10000], 0);
      expect(
        result.currentShift.currency.denominations,
        <int>[2000, 10000],
      );
    });

    test('reset sin fondo vuelve a apertura 0', () async {
      await repo.setOpeningFloat(12345);
      final CurrentShift fresh = await repo.resetCurrentShift();
      expect(fresh.openingFloat, 0);
      expect((await repo.loadState()).currentShift.openingFloat, 0);
    });
  });

  group('Resumen de cierre WhatsApp', () {
    test('incluye etiquetas en español y montos COP', () {
      // Esperado: 50000 + 8000 - 2500 = 55500. Contado: 2000 + 5000
      // + 2×20000 + 8500 monedas = 55500 -> diferencia exacta.
      final ShiftSnapshot snapshot = CurrentShift(
        openingFloat: 50000,
        coins: 8500,
        noteCounts: <int, int>{
          2000: 1,
          5000: 1,
          10000: 0,
          20000: 2,
          50000: 0,
          100000: 0,
        },
        entries: <LedgerEntry>[
          LedgerEntry(
            id: 1,
            kind: EntryKind.sale,
            amount: 5000,
            note: 'Venta mostrador',
            createdAt: DateTime(2026, 1, 1, 10),
          ),
          LedgerEntry(
            id: 2,
            kind: EntryKind.sale,
            amount: 3000,
            note: '',
            createdAt: DateTime(2026, 1, 1, 11),
          ),
          LedgerEntry(
            id: 3,
            kind: EntryKind.purchase,
            amount: 2500,
            note: 'Compra',
            createdAt: DateTime(2026, 1, 1, 12),
          ),
        ],
      ).toSnapshot(id: 9, createdAt: DateTime(2026, 1, 2, 19, 30));

      final String summary =
          formatClosingSummary(snapshot, AppLocalizationsEs());
      expect(summary, contains('*CIERRE DE TURNO'));
      expect(summary, contains('Base inicial:'));
      expect(summary, contains('Ventas:'));
      expect(summary, contains('Efectivo contado:'));
      expect(summary, contains('Compras:'));
      expect(summary, contains('Diferencia:'));
      expect(summary.contains('Exacto'), isTrue);
      // Detalle que justifica los totales: cada movimiento con su monto.
      // La venta sin nota usa la etiqueta por defecto.
      expect(summary, contains('• Venta mostrador:'));
      expect(summary, contains('5.000'));
      expect(summary, contains('• Venta rápida:'));
      expect(summary, contains('3.000'));
      expect(summary, contains('• Compra:'));
      expect(summary, contains('2.500'));
      // Sin desglose de billetes, sin efectivo suelto y sin esperado.
      expect(summary, isNot(contains('Billetes:')));
      expect(summary, isNot(contains('Efectivo esperado:')));
      expect(summary, isNot(contains('sencillo')));
      // Orden fijo: base → ventas → contado → compras → diferencia.
      final int iBase = summary.indexOf('Base inicial:');
      final int iVentas = summary.indexOf('Ventas:');
      final int iContado = summary.indexOf('Efectivo contado:');
      final int iCompras = summary.indexOf('Compras:');
      final int iDiferencia = summary.indexOf('Diferencia:');
      expect(iBase, greaterThanOrEqualTo(0));
      expect(iBase, lessThan(iVentas));
      expect(iVentas, lessThan(iContado));
      expect(iContado, lessThan(iCompras));
      expect(iCompras, lessThan(iDiferencia));
      // El detalle va bajo su total: ventas entre Ventas y Contado;
      // compras entre Compras y Diferencia.
      final int iVentaDetalle = summary.indexOf('• Venta mostrador:');
      final int iCompraDetalle = summary.indexOf('• Compra:');
      expect(iVentaDetalle, greaterThan(iVentas));
      expect(iVentaDetalle, lessThan(iContado));
      expect(iCompraDetalle, greaterThan(iCompras));
      expect(iCompraDetalle, lessThan(iDiferencia));
    });

    test('cierre viejo sin movimientos guardados: solo totales', () {
      final ShiftSnapshot legacy = ShiftSnapshot(
        id: 3,
        createdAt: DateTime(2026, 1, 1, 20),
        currency: CurrencyConfig.cop,
        openingFloat: 10000,
        sales: 4000,
        purchases: 1000,
        expected: 13000,
        counted: 13000,
        variance: 0,
        noteCounts: const <int, int>{},
        coins: 0,
      );
      final String summary = formatClosingSummary(legacy, AppLocalizationsEs());
      expect(summary, contains('Ventas:'));
      expect(summary, contains('4.000'));
      expect(summary, contains('Compras:'));
      expect(summary, contains('1.000'));
      expect(summary, isNot(contains('•')));
    });
  });
}
