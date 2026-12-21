import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:smart_calculator/data/shared_preferences_shift_repository.dart';
import 'package:smart_calculator/domain/entities/shift.dart';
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
        openingFloatCop: 50000,
        coinsCop: 1500,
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
            amountCop: 12000,
            note: 'Venta',
            createdAt: DateTime(2026, 1, 1, 10, 30),
          ),
        ],
      );
      final Map<String, Object?> json = shift.toJson();
      expect(json['version'], shiftStorageVersion);
      final CurrentShift restored = CurrentShift.fromJson(json);
      expect(restored.openingFloatCop, 50000);
      expect(restored.coinsCop, 1500);
      expect(restored.noteCounts[5000], 2);
      expect(restored.entries.single.amountCop, 12000);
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
          'amountCop': 5000,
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
      expect(CurrentShift.empty().openingFloatCop, 0);
    });
  });

  group('Fórmulas de conciliación (enteros COP)', () {
    test('expected = fondo + ventas - compras; counted y variance', () {
      final CurrentShift shift = CurrentShift(
        openingFloatCop: 50000,
        coinsCop: 500,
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
            amountCop: 12000,
            note: 'Venta',
            createdAt: DateTime(2026, 1, 1),
          ),
          LedgerEntry(
            id: 2,
            kind: EntryKind.purchase,
            amountCop: 7000,
            note: 'Compra',
            createdAt: DateTime(2026, 1, 1),
          ),
        ],
      );
      expect(shift.salesCop, 12000);
      expect(shift.purchasesCop, 7000);
      expect(shift.expectedCop, 55000);
      expect(shift.countedCop, 54500);
      expect(shift.varianceCop, -500);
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
      expect(result.currentShift.openingFloatCop, 0);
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
      expect(result.currentShift.openingFloatCop, 0);
      expect(result.currentShift.entries, isEmpty);
    });

    test('JSON corrupto del historial no pierde el turno actual', () async {
      await repo.setOpeningFloat(30000);
      store.data[SharedPreferencesShiftRepository.historyKey] = '###';
      final result = await repo.loadState();
      expect(result.recoveredFromCorruption, isTrue);
      expect(result.currentShift.openingFloatCop, 30000);
      expect(result.history, isEmpty);
    });

    test('cada mutación persiste de inmediato en la clave versionada',
        () async {
      await repo.setOpeningFloat(40000);
      await repo.setCoins(2500);
      await repo.setNoteCount(50000, 2);
      final LedgerEntry entry = await repo.addEntry(
        kind: EntryKind.sale,
        amountCop: 15000,
        note: 'Venta mostrador',
      );
      await repo.addEntry(
        kind: EntryKind.purchase,
        amountCop: 6000,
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
      expect(shift.openingFloatCop, 40000);
      expect(shift.coinsCop, 2500);
      expect(shift.noteCounts[50000], 2);
      expect(shift.salesCop, 15000);
      expect(shift.purchasesCop, 6000);
      expect(shift.expectedCop, 49000);

      await repo.deleteEntry(entry.id);
      final afterDelete = await repo.loadState();
      expect(afterDelete.currentShift.entries, hasLength(1));
      expect(afterDelete.currentShift.salesCop, 0);
    });

    test('validaciones de escritura lanzan ArgumentError', () async {
      expect(
        () => repo.addEntry(
          kind: EntryKind.sale,
          amountCop: 0,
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
        amountCop: 10000,
        note: 'Venta',
      );
      final CurrentShift before = (await repo.loadState()).currentShift;
      final ShiftSnapshot snapshot = before.toSnapshot(
        id: 42,
        createdAt: DateTime(2026, 6, 1, 18, 0),
      );
      expect(snapshot.expectedCop, 30000);
      await repo.saveClosing(snapshot);

      final CurrentShift fresh =
          await repo.resetCurrentShift(newOpeningFloatCop: 30000);
      expect(fresh.openingFloatCop, 30000);
      expect(fresh.entries, isEmpty);

      final result = await repo.loadState();
      expect(result.history, hasLength(1));
      expect(result.history.single.id, 42);
      expect(result.history.single.salesCop, 10000);
      expect(
        store.data.containsKey(SharedPreferencesShiftRepository.historyKey),
        isTrue,
      );
    });

    test('deleteClosing elimina solo el cierre indicado y persiste', () async {
      ShiftSnapshot snap(int id) => CurrentShift(
            openingFloatCop: 10000,
            noteCounts: <int, int>{
              for (final int d in denominations) d: 0,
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
        amountCop: 10000,
        note: 'Venta',
      );
      final ShiftSnapshot snap = (await repo.loadState())
          .currentShift
          .toSnapshot(id: 7, createdAt: DateTime(2026, 1, 1));
      await repo.saveClosing(snap);

      await repo.clearAllData();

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
      expect(result.currentShift.openingFloatCop, 0);
      expect(result.currentShift.entries, isEmpty);
      expect(result.history, isEmpty);
      expect(result.recoveredFromCorruption, isFalse);
    });

    test('reset sin fondo vuelve a apertura 0', () async {
      await repo.setOpeningFloat(12345);
      final CurrentShift fresh = await repo.resetCurrentShift();
      expect(fresh.openingFloatCop, 0);
      expect((await repo.loadState()).currentShift.openingFloatCop, 0);
    });
  });

  group('Resumen de cierre WhatsApp', () {
    test('incluye etiquetas en español y montos COP', () {
      // Esperado: 50000 - 2500 = 47500. Contado: 2000 + 5000 + 2×20000
      // + 500 monedas = 47500 -> diferencia exacta.
      final ShiftSnapshot snapshot = CurrentShift(
        openingFloatCop: 50000,
        coinsCop: 500,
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
            kind: EntryKind.purchase,
            amountCop: 2500,
            note: 'Compra',
            createdAt: DateTime(2026, 1, 1),
          ),
        ],
      ).toSnapshot(id: 9, createdAt: DateTime(2026, 1, 2, 19, 30));

      final String summary = formatClosingSummary(snapshot);
      expect(summary, contains('*CIERRE DE TURNO'));
      expect(summary, contains('Fondo inicial:'));
      expect(summary, contains('Efectivo esperado:'));
      expect(summary, contains('Efectivo contado:'));
      expect(summary, contains('Diferencia:'));
      expect(summary, contains('Monedas/sencillo:'));
      expect(summary.contains('Exacto'), isTrue);
    });
  });
}
