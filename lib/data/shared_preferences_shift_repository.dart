import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/entities/shift.dart';
import '../domain/repositories/shift_storage_repository.dart';

/// Almacén clave-valor mínimo sobre el que se apoya la persistencia.
///
/// Datación: solo `shared_preferences` en producción; las pruebas usan una
/// implementación en memoria con la misma interfaz.
abstract interface class KeyValueStore {
  Future<String?> getString(String key);
  Future<void> setString(String key, String value);
  Future<void> remove(String key);
}

class SharedPreferencesKeyValueStore implements KeyValueStore {
  Future<SharedPreferences>? _prefs;

  Future<SharedPreferences> _instance() =>
      _prefs ??= SharedPreferences.getInstance();

  @override
  Future<String?> getString(String key) async {
    final SharedPreferences prefs = await _instance();
    return prefs.getString(key);
  }

  @override
  Future<void> setString(String key, String value) async {
    final SharedPreferences prefs = await _instance();
    final bool ok = await prefs.setString(key, value);
    if (!ok) {
      throw const ShiftStorageException(
        'No se pudo escribir el almacenamiento local.',
      );
    }
  }

  @override
  Future<void> remove(String key) async {
    final SharedPreferences prefs = await _instance();
    final bool ok = await prefs.remove(key);
    if (!ok) {
      throw const ShiftStorageException(
        'No se pudo borrar el almacenamiento local.',
      );
    }
  }
}

/// Persistencia device-only sin base de datos.
///
/// Guarda dos cadenas JSON versionadas en `shared_preferences`:
/// - `smart_calc_current_shift_v1`: turno abierto (fondo, movimientos,
///   conteo de billetes y monedas).
/// - `smart_calc_history_v1`: lista de cierres guardados.
///
/// JSON ausente -> turno vacío limpio. JSON corrupto -> turno vacío limpio
/// con marca de recuperación (sin crashear). Falla de escritura/lectura del
/// almacén -> [ShiftStorageException] para el estado Error + retry de la UI.
class SharedPreferencesShiftRepository implements ShiftStorageRepository {
  SharedPreferencesShiftRepository(this._store);

  factory SharedPreferencesShiftRepository.sharedPreferences() =>
      SharedPreferencesShiftRepository(SharedPreferencesKeyValueStore());

  static const String currentShiftKey = 'smart_calc_current_shift_v1';
  static const String historyKey = 'smart_calc_history_v1';

  final KeyValueStore _store;

  @override
  Future<ShiftLoadResult> loadState() async {
    final String? currentRaw;
    final String? historyRaw;
    try {
      currentRaw = await _store.getString(currentShiftKey);
      historyRaw = await _store.getString(historyKey);
    } catch (e) {
      throw ShiftStorageException(
        'No se pudo leer el almacenamiento local.',
        cause: e,
      );
    }

    bool recovered = false;
    CurrentShift current = CurrentShift.empty();
    if (currentRaw != null) {
      try {
        current = _decodeCurrent(currentRaw);
      } on FormatException {
        recovered = true;
      }
    }

    List<ShiftSnapshot> history = <ShiftSnapshot>[];
    if (historyRaw != null) {
      try {
        history = _decodeHistory(historyRaw);
      } on FormatException {
        recovered = true;
      }
    }

    return ShiftLoadResult(
      currentShift: current,
      // Más reciente primero, igual que el ORDER BY created_at DESC legacy.
      // El almacenamiento conserva orden de inserción; solo se invierte aquí.
      history: history.reversed.toList(),
      recoveredFromCorruption: recovered,
    );
  }

  @override
  Future<void> saveCurrentShift(CurrentShift shift) async {
    _validateShift(shift);
    await _writeCurrent(shift);
  }

  @override
  Future<LedgerEntry> addEntry({
    required EntryKind kind,
    required int amountCop,
    required String note,
  }) async {
    if (amountCop < 1 || amountCop > maxAmountCop) {
      throw ArgumentError('Monto inválido.');
    }
    final CurrentShift current = await _readCurrentOrEmpty();
    int id = DateTime.now().microsecondsSinceEpoch;
    final Set<int> existingIds = <int>{
      for (final LedgerEntry e in current.entries) e.id,
    };
    while (existingIds.contains(id)) {
      id++;
    }
    final LedgerEntry entry = LedgerEntry(
      id: id,
      kind: kind,
      amountCop: amountCop,
      note: note.trim().isEmpty
          ? (kind == EntryKind.sale ? 'Venta rápida' : 'Compra rápida')
          : note.trim(),
      createdAt: DateTime.now(),
    );
    await _writeCurrent(
      current.copyWith(entries: <LedgerEntry>[...current.entries, entry]),
    );
    return entry;
  }

  @override
  Future<void> deleteEntry(int id) async {
    final CurrentShift current = await _readCurrentOrEmpty();
    final List<LedgerEntry> remaining =
        current.entries.where((LedgerEntry e) => e.id != id).toList();
    await _writeCurrent(current.copyWith(entries: remaining));
  }

  @override
  Future<void> setOpeningFloat(int amountCop) async {
    _requireMoney(amountCop, 'Fondo inicial');
    final CurrentShift current = await _readCurrentOrEmpty();
    await _writeCurrent(current.copyWith(openingFloatCop: amountCop));
  }

  @override
  Future<void> setCoins(int amountCop) async {
    _requireMoney(amountCop, 'Monedas');
    final CurrentShift current = await _readCurrentOrEmpty();
    await _writeCurrent(current.copyWith(coinsCop: amountCop));
  }

  @override
  Future<void> setNoteCount(int denomination, int count) async {
    if (!denominations.contains(denomination)) {
      throw ArgumentError('Denominación COP no válida.');
    }
    if (count < 0 || count > maxNoteCount) {
      throw ArgumentError('Conteo fuera del rango permitido.');
    }
    final CurrentShift current = await _readCurrentOrEmpty();
    final Map<int, int> counts = Map<int, int>.from(current.noteCounts);
    counts[denomination] = count;
    await _writeCurrent(current.copyWith(noteCounts: counts));
  }

  @override
  Future<void> saveClosing(ShiftSnapshot snapshot) async {
    _validateSnapshot(snapshot);
    final List<ShiftSnapshot> history = await _readHistoryOrEmpty();
    history.add(snapshot);
    await _writeHistory(history);
  }

  @override
  Future<CurrentShift> resetCurrentShift({int? newOpeningFloatCop}) async {
    final int opening = newOpeningFloatCop ?? 0;
    _requireMoney(opening, 'Fondo inicial');
    final CurrentShift fresh = CurrentShift.empty().copyWith(
      openingFloatCop: opening,
    );
    await _writeCurrent(fresh);
    return fresh;
  }

  @override
  Future<void> deleteClosing(int id) async {
    final List<ShiftSnapshot> history = await _readHistoryOrEmpty();
    final List<ShiftSnapshot> remaining =
        history.where((ShiftSnapshot s) => s.id != id).toList();
    await _writeHistory(remaining);
  }

  @override
  Future<void> clearAllData() async {
    try {
      await _store.remove(currentShiftKey);
      await _store.remove(historyKey);
    } on ShiftStorageException {
      rethrow;
    } catch (e) {
      throw ShiftStorageException(
        'No se pudieron eliminar los datos del dispositivo.',
        cause: e,
      );
    }
  }

  Future<CurrentShift> _readCurrentOrEmpty() async {
    final String? raw;
    try {
      raw = await _store.getString(currentShiftKey);
    } catch (e) {
      throw ShiftStorageException(
        'No se pudo leer el almacenamiento local.',
        cause: e,
      );
    }
    if (raw == null) {
      return CurrentShift.empty();
    }
    try {
      return _decodeCurrent(raw);
    } on FormatException {
      return CurrentShift.empty();
    }
  }

  Future<List<ShiftSnapshot>> _readHistoryOrEmpty() async {
    final String? raw;
    try {
      raw = await _store.getString(historyKey);
    } catch (e) {
      throw ShiftStorageException(
        'No se pudo leer el almacenamiento local.',
        cause: e,
      );
    }
    if (raw == null) {
      return <ShiftSnapshot>[];
    }
    try {
      return _decodeHistory(raw);
    } on FormatException {
      return <ShiftSnapshot>[];
    }
  }

  Future<void> _writeCurrent(CurrentShift shift) async {
    try {
      await _store.setString(currentShiftKey, jsonEncode(shift.toJson()));
    } on ShiftStorageException {
      rethrow;
    } catch (e) {
      throw ShiftStorageException(
        'No se pudo guardar el turno en el dispositivo.',
        cause: e,
      );
    }
  }

  Future<void> _writeHistory(List<ShiftSnapshot> history) async {
    try {
      await _store.setString(
        historyKey,
        jsonEncode(
          history.map((ShiftSnapshot s) => s.toJson()).toList(),
        ),
      );
    } on ShiftStorageException {
      rethrow;
    } catch (e) {
      throw ShiftStorageException(
        'No se pudo guardar el historial en el dispositivo.',
        cause: e,
      );
    }
  }

  CurrentShift _decodeCurrent(String raw) {
    final Object? decoded = _normalize(jsonDecode(raw));
    if (decoded is Map<String, Object?>) {
      return CurrentShift.fromJson(decoded);
    }
    throw const FormatException('Turno actual ilegible.');
  }

  List<ShiftSnapshot> _decodeHistory(String raw) {
    final Object? decoded = _normalize(jsonDecode(raw));
    if (decoded is! List<Object?>) {
      throw const FormatException('Historial ilegible.');
    }
    final List<ShiftSnapshot> result = <ShiftSnapshot>[];
    for (final Object? item in decoded) {
      if (item is Map<String, Object?>) {
        try {
          result.add(ShiftSnapshot.fromJson(item));
        } on FormatException {
          // Cierre individual corrupto: se omite sin tumbar el historial.
        }
      }
    }
    return result;
  }

  /// Convierte el árbol de `jsonDecode` a mapas y listas tipados
  /// (Object?), para que el dominio reciba `Map<String, Object?>` limpio.
  Object? _normalize(Object? value) {
    if (value is Map) {
      final Map<String, Object?> map = <String, Object?>{};
      for (final Object? entry in value.entries) {
        if (entry is MapEntry) {
          final Object? key = entry.key;
          if (key is String) {
            map[key] = _normalize(entry.value as Object?);
          }
        }
      }
      return map;
    }
    if (value is List) {
      final List<Object?> list = <Object?>[];
      for (final Object? item in value) {
        list.add(_normalize(item));
      }
      return list;
    }
    return value;
  }

  void _validateShift(CurrentShift shift) {
    _requireMoney(shift.openingFloatCop, 'Fondo inicial');
    _requireMoney(shift.coinsCop, 'Monedas');
    for (final MapEntry<int, int> item in shift.noteCounts.entries) {
      if (!denominations.contains(item.key)) {
        throw ArgumentError('Denominación COP no válida.');
      }
      if (item.value < 0 || item.value > maxNoteCount) {
        throw ArgumentError('Conteo fuera del rango permitido.');
      }
    }
    for (final LedgerEntry entry in shift.entries) {
      if (entry.amountCop < 1 || entry.amountCop > maxAmountCop) {
        throw ArgumentError('Monto de movimiento inválido.');
      }
    }
  }

  void _validateSnapshot(ShiftSnapshot snapshot) {
    _requireMoney(snapshot.openingFloatCop, 'Fondo inicial');
    _requireMoney(snapshot.salesCop, 'Ventas');
    _requireMoney(snapshot.purchasesCop, 'Compras');
    _requireMoney(snapshot.countedCop, 'Efectivo contado');
    _requireMoney(snapshot.coinsCop, 'Monedas');
    if (snapshot.expectedCop.abs() > maxAmountCop ||
        snapshot.varianceCop.abs() > maxAmountCop) {
      throw ArgumentError('Cierre fuera del rango permitido.');
    }
    for (final MapEntry<int, int> item in snapshot.noteCounts.entries) {
      if (!denominations.contains(item.key)) {
        throw ArgumentError('Denominación COP no válida.');
      }
      if (item.value < 0 || item.value > maxNoteCount) {
        throw ArgumentError('Conteo fuera del rango permitido.');
      }
    }
  }

  void _requireMoney(int amountCop, String label) {
    if (amountCop < 0 || amountCop > maxAmountCop) {
      throw ArgumentError('$label fuera del rango permitido (0 a '
          '$maxAmountCop).');
    }
  }
}
