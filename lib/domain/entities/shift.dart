/// Entidades de dominio del turno de caja (COP, solo enteros).
///
/// Sin dependencias de Flutter ni de almacenamiento: la serialización JSON
/// vive aquí (mapa de clave String a Object?) y la persistencia en `data/`.
library;

const List<int> denominations = <int>[2000, 5000, 10000, 20000, 50000, 100000];
const int maxAmountCop = 1000000000;
const int maxNoteCount = 100000;
const int shiftStorageVersion = 1;

enum EntryKind { sale, purchase }

class LedgerEntry {
  const LedgerEntry({
    required this.id,
    required this.kind,
    required this.amountCop,
    required this.note,
    required this.createdAt,
  });

  final int id;
  final EntryKind kind;
  final int amountCop;
  final String note;
  final DateTime createdAt;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'kind': kind.name,
        'amountCop': amountCop,
        'note': note,
        'createdAt': createdAt.toIso8601String(),
      };

  /// Parsea tolerante a nivel de entrada individual: la repositorio decide
  /// omitir entradas malformadas sin tumbar todo el turno.
  factory LedgerEntry.fromJson(Map<String, Object?> json) {
    final Object? idValue = json['id'];
    final Object? kindValue = json['kind'];
    final Object? amountValue = json['amountCop'];
    final Object? createdValue = json['createdAt'];
    if (idValue is! int || amountValue is! int || createdValue is! String) {
      throw const FormatException('Entrada de turno malformada.');
    }
    if (amountValue < 1 || amountValue > maxAmountCop) {
      throw const FormatException('Monto de entrada fuera de rango.');
    }
    final EntryKind kind;
    if (kindValue == EntryKind.sale.name) {
      kind = EntryKind.sale;
    } else if (kindValue == EntryKind.purchase.name) {
      kind = EntryKind.purchase;
    } else {
      throw const FormatException('Tipo de entrada desconocido.');
    }
    final DateTime createdAt = DateTime.parse(createdValue);
    final Object? noteValue = json['note'];
    return LedgerEntry(
      id: idValue,
      kind: kind,
      amountCop: amountValue,
      note: noteValue is String ? noteValue : '',
      createdAt: createdAt,
    );
  }
}

class ShiftSnapshot {
  const ShiftSnapshot({
    required this.id,
    required this.createdAt,
    required this.openingFloatCop,
    required this.salesCop,
    required this.purchasesCop,
    required this.expectedCop,
    required this.countedCop,
    required this.varianceCop,
    required this.noteCounts,
    required this.coinsCop,
  });

  final int id;
  final DateTime createdAt;
  final int openingFloatCop;
  final int salesCop;
  final int purchasesCop;
  final int expectedCop;
  final int countedCop;
  final int varianceCop;
  final Map<int, int> noteCounts;
  final int coinsCop;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'createdAt': createdAt.toIso8601String(),
        'openingFloatCop': openingFloatCop,
        'salesCop': salesCop,
        'purchasesCop': purchasesCop,
        'expectedCop': expectedCop,
        'countedCop': countedCop,
        'varianceCop': varianceCop,
        'noteCounts': encodeNoteCounts(noteCounts),
        'coinsCop': coinsCop,
      };

  factory ShiftSnapshot.fromJson(Map<String, Object?> json) {
    final Object? idValue = json['id'];
    final Object? createdValue = json['createdAt'];
    if (idValue is! int || createdValue is! String) {
      throw const FormatException('Cierre de turno malformado.');
    }
    int readMoney(String key) {
      final Object? value = json[key];
      if (value is! int) {
        throw FormatException('Campo monetario "$key" inválido.');
      }
      return value;
    }

    final int variance = readMoney('varianceCop');
    if (variance.abs() > maxAmountCop) {
      throw const FormatException('Diferencia fuera de rango.');
    }
    return ShiftSnapshot(
      id: idValue,
      createdAt: DateTime.parse(createdValue),
      openingFloatCop: _sanitizeMoney(json['openingFloatCop']),
      salesCop: _sanitizeMoney(json['salesCop']),
      purchasesCop: _sanitizeMoney(json['purchasesCop']),
      expectedCop: _sanitizeExpected(json['expectedCop']),
      countedCop: _sanitizeMoney(json['countedCop']),
      varianceCop: variance,
      noteCounts: decodeNoteCounts(json['noteCounts']),
      coinsCop: _sanitizeMoney(json['coinsCop']),
    );
  }
}

/// Estado completo del turno abierto.
///
/// [openingFloatCop] es opcional en el negocio: por defecto `0`.
class CurrentShift {
  const CurrentShift({
    this.openingFloatCop = 0,
    this.coinsCop = 0,
    required this.noteCounts,
    required this.entries,
  });

  factory CurrentShift.empty() => CurrentShift(
        noteCounts: <int, int>{for (final int d in denominations) d: 0},
        entries: const <LedgerEntry>[],
      );

  final int openingFloatCop;
  final int coinsCop;
  final Map<int, int> noteCounts;
  final List<LedgerEntry> entries;

  int get salesCop => entries
      .where((LedgerEntry e) => e.kind == EntryKind.sale)
      .fold<int>(0, (int sum, LedgerEntry e) => sum + e.amountCop);

  int get purchasesCop => entries
      .where((LedgerEntry e) => e.kind == EntryKind.purchase)
      .fold<int>(0, (int sum, LedgerEntry e) => sum + e.amountCop);

  int get expectedCop {
    try {
      return Reconciliation.expected(
        openingFloatCop: openingFloatCop,
        salesCop: salesCop,
        purchasesCop: purchasesCop,
      );
    } on ArgumentError {
      // Los montos individuales ya se validaron al escribir; solo la suma
      // acumulada puede desbordar el límite. Se acota sin tumbar la UI.
      final int raw = openingFloatCop + salesCop - purchasesCop;
      return raw.clamp(-maxAmountCop, maxAmountCop);
    }
  }

  int get countedCop {
    try {
      return Reconciliation.counted(noteCounts, coinsCop);
    } on ArgumentError {
      int total = coinsCop;
      for (final MapEntry<int, int> item in noteCounts.entries) {
        if (denominations.contains(item.key)) {
          total += item.key * item.value.clamp(0, maxNoteCount);
        }
      }
      return total.clamp(0, maxAmountCop);
    }
  }

  int get varianceCop => countedCop - expectedCop;

  ShiftSnapshot toSnapshot({required int id, required DateTime createdAt}) {
    return ShiftSnapshot(
      id: id,
      createdAt: createdAt,
      openingFloatCop: openingFloatCop,
      salesCop: salesCop,
      purchasesCop: purchasesCop,
      expectedCop: expectedCop,
      countedCop: countedCop,
      varianceCop: varianceCop,
      noteCounts: Map<int, int>.from(noteCounts),
      coinsCop: coinsCop,
    );
  }

  CurrentShift copyWith({
    int? openingFloatCop,
    int? coinsCop,
    Map<int, int>? noteCounts,
    List<LedgerEntry>? entries,
  }) {
    return CurrentShift(
      openingFloatCop: openingFloatCop ?? this.openingFloatCop,
      coinsCop: coinsCop ?? this.coinsCop,
      noteCounts: noteCounts ?? this.noteCounts,
      entries: entries ?? this.entries,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'version': shiftStorageVersion,
        'openingFloatCop': openingFloatCop,
        'coinsCop': coinsCop,
        'noteCounts': encodeNoteCounts(noteCounts),
        'entries': entries.map((LedgerEntry e) => e.toJson()).toList(),
      };

  factory CurrentShift.fromJson(Map<String, Object?> json) {
    final Object? version = json['version'];
    if (version != shiftStorageVersion) {
      throw const FormatException('Versión de turno no soportada.');
    }
    final List<LedgerEntry> parsedEntries = <LedgerEntry>[];
    final Object? rawEntries = json['entries'];
    if (rawEntries is List<Object?>) {
      for (final Object? item in rawEntries) {
        if (item is Map<String, Object?>) {
          try {
            parsedEntries.add(LedgerEntry.fromJson(item));
          } on FormatException {
            // Entrada individual corrupta: se omite, el resto sigue válido.
          }
        }
      }
    }
    return CurrentShift(
      openingFloatCop: _sanitizeMoney(json['openingFloatCop']),
      coinsCop: _sanitizeMoney(json['coinsCop']),
      noteCounts: decodeNoteCounts(json['noteCounts']),
      entries: parsedEntries,
    );
  }
}

Map<String, Object?> encodeNoteCounts(Map<int, int> counts) {
  return <String, Object?>{
    for (final int d in denominations) '$d': counts[d] ?? 0,
  };
}

Map<int, int> decodeNoteCounts(Object? raw) {
  final Map<int, int> counts = <int, int>{
    for (final int d in denominations) d: 0,
  };
  if (raw is Map<String, Object?>) {
    for (final MapEntry<String, Object?> entry in raw.entries) {
      final int? denomination = int.tryParse(entry.key);
      final Object? value = entry.value;
      if (denomination != null &&
          counts.containsKey(denomination) &&
          value is int) {
        counts[denomination] = value.clamp(0, maxNoteCount);
      }
    }
  }
  return counts;
}

int _sanitizeMoney(Object? value) {
  if (value is int) {
    return value.clamp(0, maxAmountCop);
  }
  return 0;
}

int _sanitizeExpected(Object? value) {
  if (value is int) {
    return value.clamp(-maxAmountCop, maxAmountCop);
  }
  return 0;
}

class Reconciliation {
  const Reconciliation._();

  /// `expectedCash = openingFloat + totalSales - totalPurchases`
  static int expected({
    required int openingFloatCop,
    required int salesCop,
    required int purchasesCop,
  }) {
    _validateMoney(openingFloatCop);
    _validateMoney(salesCop);
    _validateMoney(purchasesCop);
    final int value = openingFloatCop + salesCop - purchasesCop;
    if (value.abs() > maxAmountCop) {
      throw ArgumentError('El resultado supera el límite permitido.');
    }
    return value;
  }

  /// `countedCash = sum(denomination * count) + coins`
  static int counted(Map<int, int> counts, int coinsCop) {
    _validateMoney(coinsCop);
    int total = coinsCop;
    for (final MapEntry<int, int> item in counts.entries) {
      if (!denominations.contains(item.key) ||
          item.value < 0 ||
          item.value > maxNoteCount) {
        throw ArgumentError('Conteo de billetes inválido.');
      }
      total += item.key * item.value;
      if (total > maxAmountCop) {
        throw ArgumentError('El conteo supera el límite permitido.');
      }
    }
    return total;
  }

  /// `variance = countedCash - expectedCash`
  static int variance(int countedCop, int expectedCop) =>
      countedCop - expectedCop;

  static void _validateMoney(int amount) {
    if (amount < 0 || amount > maxAmountCop) {
      throw ArgumentError('Monto COP fuera del rango permitido.');
    }
  }
}
