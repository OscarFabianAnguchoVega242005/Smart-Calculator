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

/// Resultado de cargar turno actual + historial + moneda desde el dispositivo.
class ShiftLoadResult {
  const ShiftLoadResult({
    required this.currentShift,
    required this.history,
    required this.currencyConfig,
    this.recoveredFromCorruption = false,
  });

  final CurrentShift currentShift;
  final List<ShiftSnapshot> history;

  /// Moneda configurada por el usuario (COP por defecto si nunca se guardó).
  final CurrencyConfig currencyConfig;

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

  /// Agrega una venta/compra (en unidades menores) y persiste de inmediato.
  /// Devuelve la entrada creada.
  Future<LedgerEntry> addEntry({
    required EntryKind kind,
    required int amount,
    required String note,
  });

  /// Elimina un movimiento por id y persiste de inmediato.
  Future<void> deleteEntry(int id);

  /// Fija fondo de apertura (opcional, por defecto 0) y persiste.
  Future<void> setOpeningFloat(int amount);

  /// Restaura un movimiento eliminado (deshacer). Sin efecto si su id ya
  /// está presente en el turno.
  Future<void> restoreEntry(LedgerEntry entry);

  /// Fija el efectivo suelto (unidades menores) y persiste. Si el monto
  /// es > 0, borra el conteo de billetes: ambos métodos son excluyentes
  /// para que el contado nunca sume dos veces.
  Future<void> setCoins(int amount);

  /// Fija conteo de una denominación y persiste. Si el conteo queda > 0,
  /// pone el efectivo suelto en cero (ver [setCoins]).
  Future<void> setNoteCount(int denomination, int count);

  /// Guarda una foto de cierre en el historial y persiste de inmediato.
  Future<void> saveClosing(ShiftSnapshot snapshot);

  /// Reinicia el turno abierto (conserva historial). Si se pasa
  /// [newOpeningFloat], el turno nuevo abre con ese fondo.
  Future<CurrentShift> resetCurrentShift({int? newOpeningFloat});

  /// Elimina un cierre del historial por id y persiste de inmediato.
  Future<void> deleteClosing(int id);

  /// Restaura un cierre eliminado (deshacer). Sin efecto si su id ya está
  /// en el historial.
  Future<void> restoreClosing(ShiftSnapshot snapshot);

  /// Exporta turno, historial y moneda configurada como JSON (copia de
  /// seguridad portátil para compartir/guardar fuera de la app).
  Future<String> exportBackup();

  /// Importa una copia exportada con [exportBackup], reemplazando los
  /// datos actuales. JSON inválido -> [ShiftStorageException].
  Future<void> importBackup(String json);

  /// Elimina **todos** los datos guardados en el dispositivo (turno actual,
  /// historial completo y configuración de moneda, que vuelve a COP por
  /// defecto). Acción irreversible; la UI debe confirmarla.
  Future<void> clearAllData();

  /// Guarda una nueva configuración de moneda y adapta el turno abierto:
  ///
  /// - Si cambia el código ISO, el turno se reinicia vacío en la nueva
  ///   moneda (sin movimientos, fondo ni conteo): convertir montos entre
  ///   monedas no tiene sentido económico. El historial se conserva tal
  ///   cual (cada cierre guarda su propia moneda).
  /// - Si solo cambian las denominaciones (misma moneda), se conservan
  ///   fondo, monedas y movimientos, y el conteo se remapea a las nuevas
  ///   denominaciones (las que salen se descartan, las nuevas arrancan en 0).
  Future<void> saveCurrencyConfig(CurrencyConfig config);
}
