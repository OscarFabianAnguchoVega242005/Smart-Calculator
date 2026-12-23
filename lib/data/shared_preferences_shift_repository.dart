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
/// Guarda cadenas JSON versionadas en `shared_preferences`:
/// - `smart_calc_current_shift_v1`: turno abierto (fondo, movimientos,
///   conteo de billetes y monedas, moneda embebida desde el esquema v2;
///   el JSON legacy v1 en COP se sigue leyendo).
/// - `smart_calc_history_v1`: lista de cierres guardados (cada uno con su
///   propia moneda).
/// - `smart_calc_currency_config_v1`: moneda configurada por el usuario.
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
  static const String currencyConfigKey = 'smart_calc_currency_config_v1';

  final KeyValueStore _store;

  @override
  Future<ShiftLoadResult> loadState() async {
    final String? currentRaw;
    final String? historyRaw;
    final String? configRaw;
    try {
      currentRaw = await _store.getString(currentShiftKey);
      historyRaw = await _store.getString(historyKey);
      configRaw = await _store.getString(currencyConfigKey);
    } catch (e) {
      throw ShiftStorageException(
        'No se pudo leer el almacenamiento local.',
        cause: e,
      );
    }

    bool recovered = false;
    CurrencyConfig currencyConfig = CurrencyConfig.cop;
    bool configUsable = false;
    if (configRaw != null) {
      try {
        currencyConfig = _decodeConfigStrict(configRaw);
        configUsable = true;
      } on FormatException {
        recovered = true;
      }
    }

    CurrentShift current = CurrentShift.empty(currency: currencyConfig);
    if (currentRaw != null) {
      try {
        current = _decodeCurrent(
          currentRaw,
          fallbackCurrency: currencyConfig,
        );
      } on FormatException {
        recovered = true;
      }
    }
    if (!configUsable) {
      // Configuración ausente/corrupta pero turno legible: manda la moneda
      // embebida en el turno para no mezclar formato con denominaciones.
      currencyConfig = current.currency;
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
      currencyConfig: currencyConfig,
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
    required int amount,
    required String note,
  }) async {
    if (amount < 1 || amount > maxAmount) {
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
      amount: amount,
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
  Future<void> restoreEntry(LedgerEntry entry) async {
    if (entry.amount < 1 || entry.amount > maxAmount) {
      throw ArgumentError('Monto de movimiento inválido.');
    }
    final CurrentShift current = await _readCurrentOrEmpty();
    if (current.entries.any((LedgerEntry e) => e.id == entry.id)) {
      return;
    }
    await _writeCurrent(
      current.copyWith(entries: <LedgerEntry>[...current.entries, entry]),
    );
  }

  @override
  Future<void> setOpeningFloat(int amount) async {
    _requireMoney(amount, 'Fondo inicial');
    final CurrentShift current = await _readCurrentOrEmpty();
    await _writeCurrent(current.copyWith(openingFloat: amount));
  }

  @override
  // Efectivo suelto y conteo de billetes son métodos excluyentes: usar uno
  // borra el otro para que el contado nunca sume dos veces ni confunda.
  Future<void> setCoins(int amount) async {
    _requireMoney(amount, 'Monedas');
    final CurrentShift current = await _readCurrentOrEmpty();
    if (amount > 0) {
      await _writeCurrent(
        current.copyWith(
          coins: amount,
          noteCounts: <int, int>{
            for (final int d in current.currency.denominations) d: 0,
          },
        ),
      );
      return;
    }
    await _writeCurrent(current.copyWith(coins: amount));
  }

  @override
  Future<void> setNoteCount(int denomination, int count) async {
    final CurrentShift current = await _readCurrentOrEmpty();
    if (!current.currency.denominations.contains(denomination)) {
      throw ArgumentError('Denominación no válida para la moneda actual.');
    }
    if (count < 0 || count > maxNoteCount) {
      throw ArgumentError('Conteo fuera del rango permitido.');
    }
    final Map<int, int> counts = Map<int, int>.from(current.noteCounts);
    counts[denomination] = count;
    await _writeCurrent(
      current.copyWith(
        noteCounts: counts,
        // Contar billetes (>0) pone el efectivo suelto en cero.
        coins: count > 0 ? 0 : current.coins,
      ),
    );
  }

  @override
  Future<void> saveClosing(ShiftSnapshot snapshot) async {
    _validateSnapshot(snapshot);
    final List<ShiftSnapshot> history = await _readHistoryOrEmpty();
    history.add(snapshot);
    await _writeHistory(history);
  }

  @override
  Future<CurrentShift> resetCurrentShift({int? newOpeningFloat}) async {
    final int opening = newOpeningFloat ?? 0;
    _requireMoney(opening, 'Fondo inicial');
    final CurrentShift current = await _readCurrentOrEmpty();
    final CurrentShift fresh = CurrentShift.empty(
      currency: current.currency,
    ).copyWith(openingFloat: opening);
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
  Future<void> restoreClosing(ShiftSnapshot snapshot) async {
    _validateSnapshot(snapshot);
    final List<ShiftSnapshot> history = await _readHistoryOrEmpty();
    if (history.any((ShiftSnapshot s) => s.id == snapshot.id)) {
      return;
    }
    history.add(snapshot);
    await _writeHistory(history);
  }

  @override
  Future<String> exportBackup() async {
    final ShiftLoadResult result = await loadState();
    return jsonEncode(<String, Object?>{
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'currencyConfig': result.currencyConfig.toJson(),
      // El historial se exporta en orden de inserción (el de almacenamiento);
      // loadState lo devuelve invertido para la UI.
      'currentShift': result.currentShift.toJson(),
      'history':
          result.history.reversed.map((ShiftSnapshot s) => s.toJson()).toList(),
    });
  }

  @override
  Future<void> importBackup(String json) async {
    final Object? decoded;
    try {
      decoded = _normalize(jsonDecode(json));
    } on FormatException {
      throw const ShiftStorageException('La copia importada no es válida.');
    }
    if (decoded is! Map<String, Object?>) {
      throw const ShiftStorageException('La copia importada no es válida.');
    }
    final Object? rawConfig = decoded['currencyConfig'];
    final CurrencyConfig config = rawConfig is Map<String, Object?>
        ? CurrencyConfig.fromJson(rawConfig)
        : CurrencyConfig.cop;
    final Object? rawShift = decoded['currentShift'];
    if (rawShift is! Map<String, Object?>) {
      throw const ShiftStorageException('La copia importada no es válida.');
    }
    final Object? rawHistory = decoded['history'];
    if (rawHistory is! List<Object?>) {
      throw const ShiftStorageException('La copia importada no es válida.');
    }
    final CurrentShift shift;
    try {
      shift = CurrentShift.fromJson(rawShift, fallbackCurrency: config);
    } on FormatException {
      throw const ShiftStorageException('La copia importada no es válida.');
    }
    final List<ShiftSnapshot> history = <ShiftSnapshot>[];
    for (final Object? item in rawHistory) {
      if (item is Map<String, Object?>) {
        try {
          history.add(ShiftSnapshot.fromJson(item));
        } on FormatException {
          // Cierre individual corrupto: se omite, el resto sigue válido.
        }
      }
    }
    _validateShift(shift);
    await _writeConfig(config);
    await _writeCurrent(shift);
    await _writeHistory(history);
  }

  @override
  Future<void> clearAllData() async {
    try {
      await _store.remove(currentShiftKey);
      await _store.remove(historyKey);
      await _store.remove(currencyConfigKey);
    } on ShiftStorageException {
      rethrow;
    } catch (e) {
      throw ShiftStorageException(
        'No se pudieron eliminar los datos del dispositivo.',
        cause: e,
      );
    }
  }

  @override
  Future<void> saveCurrencyConfig(CurrencyConfig config) async {
    if (config.denominations.isEmpty) {
      throw ArgumentError('La moneda necesita al menos una denominación.');
    }
    await _writeConfig(config);
    final CurrentShift current = await _readCurrentOrEmpty();
    if (config.isoCode != current.currency.isoCode) {
      // Cambio de moneda: el turno se reinicia vacío en la moneda nueva.
      // El historial se conserva (cada cierre guarda su propia moneda).
      await _writeCurrent(CurrentShift.empty(currency: config));
      return;
    }
    // Misma moneda, nuevas denominaciones: remapear el conteo.
    final Map<int, int> remapped = <int, int>{
      for (final int d in config.denominations) d: current.noteCounts[d] ?? 0,
    };
    await _writeCurrent(
      current.copyWith(currency: config, noteCounts: remapped),
    );
  }

  Future<CurrencyConfig> _readCurrencyOrDefault() async {
    final String? raw;
    try {
      raw = await _store.getString(currencyConfigKey);
    } catch (e) {
      throw ShiftStorageException(
        'No se pudo leer el almacenamiento local.',
        cause: e,
      );
    }
    if (raw == null) {
      return CurrencyConfig.cop;
    }
    try {
      return _decodeConfigStrict(raw);
    } on FormatException {
      return CurrencyConfig.cop;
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
    final CurrencyConfig config = await _readCurrencyOrDefault();
    if (raw == null) {
      return CurrentShift.empty(currency: config);
    }
    try {
      return _decodeCurrent(raw, fallbackCurrency: config);
    } on FormatException {
      return CurrentShift.empty(currency: config);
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

  Future<void> _writeConfig(CurrencyConfig config) async {
    try {
      await _store.setString(currencyConfigKey, jsonEncode(config.toJson()));
    } on ShiftStorageException {
      rethrow;
    } catch (e) {
      throw ShiftStorageException(
        'No se pudo guardar la configuración de moneda.',
        cause: e,
      );
    }
  }

  CurrencyConfig _decodeConfigStrict(String raw) {
    final Object? decoded = _normalize(jsonDecode(raw));
    if (decoded is Map<String, Object?>) {
      return CurrencyConfig.fromJson(decoded);
    }
    throw const FormatException('Configuración de moneda ilegible.');
  }

  CurrentShift _decodeCurrent(String raw, {CurrencyConfig? fallbackCurrency}) {
    final Object? decoded = _normalize(jsonDecode(raw));
    if (decoded is Map<String, Object?>) {
      return CurrentShift.fromJson(decoded, fallbackCurrency: fallbackCurrency);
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
    _requireMoney(shift.openingFloat, 'Fondo inicial');
    _requireMoney(shift.coins, 'Monedas');
    for (final MapEntry<int, int> item in shift.noteCounts.entries) {
      if (!shift.currency.denominations.contains(item.key)) {
        throw ArgumentError('Denominación no válida.');
      }
      if (item.value < 0 || item.value > maxNoteCount) {
        throw ArgumentError('Conteo fuera del rango permitido.');
      }
    }
    for (final LedgerEntry entry in shift.entries) {
      if (entry.amount < 1 || entry.amount > maxAmount) {
        throw ArgumentError('Monto de movimiento inválido.');
      }
    }
  }

  void _validateSnapshot(ShiftSnapshot snapshot) {
    _requireMoney(snapshot.openingFloat, 'Fondo inicial');
    _requireMoney(snapshot.sales, 'Ventas');
    _requireMoney(snapshot.purchases, 'Compras');
    _requireMoney(snapshot.counted, 'Efectivo contado');
    _requireMoney(snapshot.coins, 'Monedas');
    if (snapshot.expected.abs() > maxAmount ||
        snapshot.variance.abs() > maxAmount) {
      throw ArgumentError('Cierre fuera del rango permitido.');
    }
    for (final MapEntry<int, int> item in snapshot.noteCounts.entries) {
      if (!snapshot.currency.denominations.contains(item.key)) {
        throw ArgumentError('Denominación no válida.');
      }
      if (item.value < 0 || item.value > maxNoteCount) {
        throw ArgumentError('Conteo fuera del rango permitido.');
      }
    }
    for (final LedgerEntry entry in snapshot.entries) {
      if (entry.amount < 1 || entry.amount > maxAmount) {
        throw ArgumentError('Movimiento del cierre fuera de rango.');
      }
    }
  }

  void _requireMoney(int amount, String label) {
    if (amount < 0 || amount > maxAmount) {
      throw ArgumentError('$label fuera del rango permitido (0 a '
          '$maxAmount).');
    }
  }
}
