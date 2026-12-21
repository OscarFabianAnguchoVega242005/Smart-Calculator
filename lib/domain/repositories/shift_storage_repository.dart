import '../entities/shift.dart';

/// Error explícito de almacenamiento local.
///
/// La UI lo muestra como estado `Error` con botón de reintento. Nunca debe
/// confundirse con JSON ausente/corrupto, que la implementación resuelve
/// devolviendo un turno vacío y marcando `recoveredFromCorruption`.
class ShiftStorageException implements Exception {
  const ShiftStorageException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => 'ShiftStorageException: $message';
}

/// Resultado de cargar turno actual + historial desde el dispositivo.
class ShiftLoadResult {
  const ShiftLoadResult({
    required this.currentShift,
    required this.history,
    this.recoveredFromCorruption = false,
  });

  final CurrentShift currentShift;
  final List<ShiftSnapshot> history;

  /// `true` cuando el JSON guardado estaba ausente con contenido inválido o
  /// corrupto y se aplicó el respaldo a un turno vacío sin crashear.
  final bool recoveredFromCorruption;
}

/// Abstracción de persistencia device-only (sin base de datos).
///
/// La UI solo conoce esta interfaz: nunca lee ni escribe claves crudas.
/// Cada método de mutación persiste de inmediato en el dispositivo.
abstract interface class ShiftStorageRepository {
  /// Carga turno abierto e historial. JSON ausente -> vacío limpio.
  /// JSON corrupto -> vacío limpio con [ShiftLoadResult.recoveredFromCorruption].
  /// Falla de E/S del almacén -> [ShiftStorageException] (UI: Error + retry).
  Future<ShiftLoadResult> loadState();

  /// Persiste el turno completo de inmediato (fondo, movimientos, conteo).
  Future<void> saveCurrentShift(CurrentShift shift);

  /// Agrega una venta/compra y persiste de inmediato. Devuelve la entrada creada.
  Future<LedgerEntry> addEntry({
    required EntryKind kind,
    required int amountCop,
    required String note,
  });

  /// Elimina un movimiento por id y persiste de inmediato.
  Future<void> deleteEntry(int id);

  /// Fija fondo de apertura (opcional, por defecto 0) y persiste.
  Future<void> setOpeningFloat(int amountCop);

  /// Fija monedas/sencillo y persiste.
  Future<void> setCoins(int amountCop);

  /// Fija conteo de una denominación COP y persiste.
  Future<void> setNoteCount(int denomination, int count);

  /// Guarda una foto de cierre en el historial y persiste de inmediato.
  Future<void> saveClosing(ShiftSnapshot snapshot);

  /// Reinicia el turno abierto (conserva historial). Si se pasa
  /// [newOpeningFloatCop], el turno nuevo abre con ese fondo.
  Future<CurrentShift> resetCurrentShift({int? newOpeningFloatCop});

  /// Elimina un cierre del historial por id y persiste de inmediato.
  Future<void> deleteClosing(int id);

  /// Elimina **todos** los datos guardados en el dispositivo (turno actual
  /// e historial completo). Acción irreversible; la UI debe confirmarla.
  Future<void> clearAllData();
}
