/// Entidades de dominio del turno de caja, agnósticas a la región.
///
/// Los montos son **enteros en unidades menores** (centavos): con
/// `decimalDigits: 0` la unidad menor es la moneda principal (COP, sin
/// cambio numérico respecto al esquema anterior); con 2 dígitos, 100
/// unidades = 1.00. Nunca se usa `double` para dinero.
///
/// Sin dependencias de Flutter ni de almacenamiento: la serialización JSON
/// vive aquí (mapa de clave String a Object?) y la persistencia en `data/`.
library;

const int maxAmount = 1000000000;
const int maxNoteCount = 100000;

/// Versión del JSON guardado. La 1 es el esquema legacy en COP
/// (`amount`, etc.); `fromJson` acepta ambas y la 1 se interpreta como
/// configuración COP (sus valores ya son unidades menores con 0 dígitos).
const int shiftStorageVersion = 2;
const int _legacyStorageVersion = 1;

int _pow10(int digits) {
  int value = 1;
  for (int i = 0; i < digits; i++) {
    value *= 10;
  }
  return value;
}

/// Configuración de moneda del usuario: código ISO, símbolo, dígitos
/// decimales, locale de formato y denominaciones contables (en unidades
/// menores, ascendentes).
class CurrencyConfig {
  const CurrencyConfig({
    required this.isoCode,
    required this.symbol,
    required this.decimalDigits,
    required this.locale,
    required this.denominations,
  });

  final String isoCode;
  final String symbol;
  final int decimalDigits;
  final String locale;
  final List<int> denominations;

  /// Unidades menores por unidad principal (100 con 2 decimales).
  int get factor => _pow10(decimalDigits);

  CurrencyConfig copyWith({List<int>? denominations}) {
    return CurrencyConfig(
      isoCode: isoCode,
      symbol: symbol,
      decimalDigits: decimalDigits,
      locale: locale,
      denominations: denominations ?? this.denominations,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is CurrencyConfig &&
        other.isoCode == isoCode &&
        other.symbol == symbol &&
        other.decimalDigits == decimalDigits &&
        other.locale == locale &&
        _sameInts(other.denominations, denominations);
  }

  @override
  int get hashCode => Object.hash(
        isoCode,
        symbol,
        decimalDigits,
        locale,
        Object.hashAll(denominations),
      );

  Map<String, Object?> toJson() => <String, Object?>{
        'isoCode': isoCode,
        'symbol': symbol,
        'decimalDigits': decimalDigits,
        'locale': locale,
        'denominations': denominations,
      };

  /// Lectura tolerante: cualquier campo inválido cae al [fallback].
  factory CurrencyConfig.fromJson(
    Map<String, Object?> json, {
    CurrencyConfig? fallback,
  }) {
    final CurrencyConfig base = fallback ?? CurrencyConfig.cop;
    final Object? iso = json['isoCode'];
    final Object? symbol = json['symbol'];
    final Object? digits = json['decimalDigits'];
    final Object? locale = json['locale'];
    final List<int> denoms = _sanitizeDenominations(
      json['denominations'],
      fallback: base.denominations,
    );
    return CurrencyConfig(
      isoCode: (iso is String && iso.trim().isNotEmpty) ? iso : base.isoCode,
      symbol: (symbol is String && symbol.isNotEmpty) ? symbol : base.symbol,
      decimalDigits: digits is int ? digits.clamp(0, 3) : base.decimalDigits,
      locale:
          (locale is String && locale.trim().isNotEmpty) ? locale : base.locale,
      denominations: denoms,
    );
  }

  static const CurrencyConfig cop = CurrencyConfig(
    isoCode: 'COP',
    symbol: r'$',
    decimalDigits: 0,
    locale: 'es_CO',
    denominations: <int>[2000, 5000, 10000, 20000, 50000, 100000],
  );

  static const CurrencyConfig mxn = CurrencyConfig(
    isoCode: 'MXN',
    symbol: r'$',
    decimalDigits: 2,
    locale: 'es_MX',
    denominations: <int>[2000, 5000, 10000, 20000, 50000, 100000],
  );

  static const CurrencyConfig usd = CurrencyConfig(
    isoCode: 'USD',
    symbol: r'US$',
    decimalDigits: 2,
    locale: 'en_US',
    denominations: <int>[100, 500, 1000, 2000, 5000, 10000],
  );

  static const CurrencyConfig cad = CurrencyConfig(
    isoCode: 'CAD',
    symbol: r'CA$',
    decimalDigits: 2,
    locale: 'en_CA',
    denominations: <int>[100, 500, 1000, 2000, 5000, 10000],
  );

  static const List<CurrencyConfig> presets = <CurrencyConfig>[
    cop,
    mxn,
    usd,
    cad,
  ];
}

bool _sameInts(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

List<int> _sanitizeDenominations(Object? raw, {required List<int> fallback}) {
  if (raw is List<Object?>) {
    final Set<int> seen = <int>{};
    final List<int> out = <int>[];
    for (final Object? item in raw) {
      if (item is int && item > 0 && item <= maxAmount && seen.add(item)) {
        out.add(item);
      }
    }
    if (out.isNotEmpty) {
      out.sort();
      return out;
    }
  }
  return List<int>.from(fallback);
}

/// Lee un campo aceptando el nombre nuevo y el legacy (`*Cop`).
Object? _field(Map<String, Object?> json, String current, String legacy) =>
    json[current] ?? json[legacy];

enum EntryKind { sale, purchase }

class LedgerEntry {
  const LedgerEntry({
    required this.id,
    required this.kind,
    required this.amount,
    required this.note,
    required this.createdAt,
  });

  final int id;
  final EntryKind kind;

  /// Monto en unidades menores de la moneda configurada.
  final int amount;
  final String note;
  final DateTime createdAt;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'kind': kind.name,
        'amount': amount,
        'note': note,
        'createdAt': createdAt.toIso8601String(),
      };

  /// Parsea tolerante a nivel de entrada individual: el repositorio decide
  /// omitir entradas malformadas sin tumbar todo el turno. Acepta el campo
  /// legacy `amount`.
  factory LedgerEntry.fromJson(Map<String, Object?> json) {
    final Object? idValue = json['id'];
    final Object? kindValue = json['kind'];
    final Object? amountValue = _field(json, 'amount', 'amountCop');
    final Object? createdValue = json['createdAt'];
    if (idValue is! int || amountValue is! int || createdValue is! String) {
      throw const FormatException('Entrada de turno malformada.');
    }
    if (amountValue < 1 || amountValue > maxAmount) {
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
      amount: amountValue,
      note: noteValue is String ? noteValue : '',
      createdAt: createdAt,
    );
  }
}

/// Foto inmutable de un cierre, con la moneda vigente al momento de cerrar
/// (para seguir mostrándolo bien aunque la configuración cambie después).
class ShiftSnapshot {
  const ShiftSnapshot({
    required this.id,
    required this.createdAt,
    required this.currency,
    required this.openingFloat,
    required this.sales,
    required this.purchases,
    required this.expected,
    required this.counted,
    required this.variance,
    required this.noteCounts,
    required this.coins,
    this.entries = const <LedgerEntry>[],
  });

  final int id;
  final DateTime createdAt;
  final CurrencyConfig currency;
  final int openingFloat;
  final int sales;
  final int purchases;
  final int expected;
  final int counted;
  final int variance;
  final Map<int, int> noteCounts;
  final int coins;

  /// Movimientos que componen [sales] y [purchases], para justificar los
  /// totales al compartir el cierre. Vacío en cierres anteriores a este
  /// campo (el JSON viejo no lo trae): ahí solo hay totales.
  final List<LedgerEntry> entries;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'createdAt': createdAt.toIso8601String(),
        'currency': currency.toJson(),
        'openingFloat': openingFloat,
        'sales': sales,
        'purchases': purchases,
        'expected': expected,
        'counted': counted,
        'variance': variance,
        'noteCounts': encodeNoteCounts(noteCounts, currency.denominations),
        'coins': coins,
        'entries': entries.map((LedgerEntry e) => e.toJson()).toList(),
      };

  factory ShiftSnapshot.fromJson(Map<String, Object?> json) {
    final Object? idValue = json['id'];
    final Object? createdValue = json['createdAt'];
    if (idValue is! int || createdValue is! String) {
      throw const FormatException('Cierre de turno malformado.');
    }
    final Object? rawCurrency = json['currency'];
    final CurrencyConfig currency = rawCurrency is Map<String, Object?>
        ? CurrencyConfig.fromJson(rawCurrency)
        : CurrencyConfig.cop;

    int readMoney(String current, String legacy) {
      final Object? value = _field(json, current, legacy);
      if (value is! int) {
        throw FormatException('Campo monetario "$current" inválido.');
      }
      return value;
    }

    final int variance = readMoney('variance', 'varianceCop');
    if (variance.abs() > maxAmount) {
      throw const FormatException('Diferencia fuera de rango.');
    }
    // El detalle de movimientos es opcional: un cierre viejo no lo trae y
    // queda solo con totales. Entrada corrupta individual se omite.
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
    return ShiftSnapshot(
      id: idValue,
      createdAt: DateTime.parse(createdValue),
      currency: currency,
      openingFloat:
          _sanitizeMoney(_field(json, 'openingFloat', 'openingFloatCop')),
      sales: _sanitizeMoney(_field(json, 'sales', 'salesCop')),
      purchases: _sanitizeMoney(_field(json, 'purchases', 'purchasesCop')),
      expected: _sanitizeExpected(_field(json, 'expected', 'expectedCop')),
      counted: _sanitizeMoney(_field(json, 'counted', 'countedCop')),
      variance: variance,
      noteCounts: decodeNoteCounts(
        json['noteCounts'],
        currency.denominations,
      ),
      coins: _sanitizeMoney(_field(json, 'coins', 'coinsCop')),
      entries: parsedEntries,
    );
  }
}

/// Estado completo del turno abierto, en la moneda configurada.
///
/// [openingFloat] es opcional en el negocio: por defecto `0` (unidades
/// menores; con COP son pesos, como antes).
class CurrentShift {
  const CurrentShift({
    this.currency = CurrencyConfig.cop,
    this.openingFloat = 0,
    this.coins = 0,
    required this.noteCounts,
    required this.entries,
  });

  factory CurrentShift.empty({CurrencyConfig currency = CurrencyConfig.cop}) =>
      CurrentShift(
        currency: currency,
        noteCounts: <int, int>{
          for (final int d in currency.denominations) d: 0
        },
        entries: const <LedgerEntry>[],
      );

  final CurrencyConfig currency;
  final int openingFloat;
  final int coins;
  final Map<int, int> noteCounts;
  final List<LedgerEntry> entries;

  int get sales => entries
      .where((LedgerEntry e) => e.kind == EntryKind.sale)
      .fold<int>(0, (int sum, LedgerEntry e) => sum + e.amount);

  int get purchases => entries
      .where((LedgerEntry e) => e.kind == EntryKind.purchase)
      .fold<int>(0, (int sum, LedgerEntry e) => sum + e.amount);

  int get expected {
    try {
      return Reconciliation.expected(
        openingFloat: openingFloat,
        sales: sales,
        purchases: purchases,
      );
    } on ArgumentError {
      // Los montos individuales ya se validaron al escribir; solo la suma
      // acumulada puede desbordar el límite. Se acota sin tumbar la UI.
      final int raw = openingFloat + sales - purchases;
      return raw.clamp(-maxAmount, maxAmount);
    }
  }

  int get counted {
    try {
      return Reconciliation.counted(noteCounts, coins, currency.denominations);
    } on ArgumentError {
      int total = coins;
      for (final MapEntry<int, int> item in noteCounts.entries) {
        if (currency.denominations.contains(item.key)) {
          total += item.key * item.value.clamp(0, maxNoteCount);
        }
      }
      return total.clamp(0, maxAmount);
    }
  }

  int get variance => counted - expected;

  ShiftSnapshot toSnapshot({required int id, required DateTime createdAt}) {
    return ShiftSnapshot(
      id: id,
      createdAt: createdAt,
      currency: currency,
      openingFloat: openingFloat,
      sales: sales,
      purchases: purchases,
      expected: expected,
      counted: counted,
      variance: variance,
      noteCounts: Map<int, int>.from(noteCounts),
      coins: coins,
      entries: List<LedgerEntry>.from(entries),
    );
  }

  CurrentShift copyWith({
    CurrencyConfig? currency,
    int? openingFloat,
    int? coins,
    Map<int, int>? noteCounts,
    List<LedgerEntry>? entries,
  }) {
    return CurrentShift(
      currency: currency ?? this.currency,
      openingFloat: openingFloat ?? this.openingFloat,
      coins: coins ?? this.coins,
      noteCounts: noteCounts ?? this.noteCounts,
      entries: entries ?? this.entries,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'version': shiftStorageVersion,
        'currency': currency.toJson(),
        'openingFloat': openingFloat,
        'coins': coins,
        'noteCounts': encodeNoteCounts(noteCounts, currency.denominations),
        'entries': entries.map((LedgerEntry e) => e.toJson()).toList(),
      };

  /// Acepta el esquema actual (v2, con moneda embebida) y el legacy v1 en
  /// COP (sin moneda: se usa [fallbackCurrency] o COP por defecto).
  factory CurrentShift.fromJson(
    Map<String, Object?> json, {
    CurrencyConfig? fallbackCurrency,
  }) {
    final Object? version = json['version'];
    if (version != shiftStorageVersion && version != _legacyStorageVersion) {
      throw const FormatException('Versión de turno no soportada.');
    }
    final Object? rawCurrency = json['currency'];
    final CurrencyConfig currency = rawCurrency is Map<String, Object?>
        ? CurrencyConfig.fromJson(rawCurrency, fallback: fallbackCurrency)
        : (fallbackCurrency ?? CurrencyConfig.cop);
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
      currency: currency,
      openingFloat:
          _sanitizeMoney(_field(json, 'openingFloat', 'openingFloatCop')),
      coins: _sanitizeMoney(_field(json, 'coins', 'coinsCop')),
      noteCounts: decodeNoteCounts(json['noteCounts'], currency.denominations),
      entries: parsedEntries,
    );
  }
}

Map<String, Object?> encodeNoteCounts(
  Map<int, int> counts,
  List<int> denominations,
) {
  return <String, Object?>{
    for (final int d in denominations) '$d': counts[d] ?? 0,
  };
}

Map<int, int> decodeNoteCounts(Object? raw, List<int> denominations) {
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
    return value.clamp(0, maxAmount);
  }
  return 0;
}

int _sanitizeExpected(Object? value) {
  if (value is int) {
    return value.clamp(-maxAmount, maxAmount);
  }
  return 0;
}

class Reconciliation {
  const Reconciliation._();

  /// `expectedCash = openingFloat + totalSales - totalPurchases`
  /// (todo en unidades menores).
  static int expected({
    required int openingFloat,
    required int sales,
    required int purchases,
  }) {
    _validateMoney(openingFloat);
    _validateMoney(sales);
    _validateMoney(purchases);
    final int value = openingFloat + sales - purchases;
    if (value.abs() > maxAmount) {
      throw ArgumentError('El resultado supera el límite permitido.');
    }
    return value;
  }

  /// `countedCash = sum(denomination * count) + coins`, con las
  /// denominaciones de la moneda configurada (unidades menores).
  static int counted(
    Map<int, int> counts,
    int coins,
    List<int> denominations,
  ) {
    _validateMoney(coins);
    int total = coins;
    for (final MapEntry<int, int> item in counts.entries) {
      if (!denominations.contains(item.key) ||
          item.value < 0 ||
          item.value > maxNoteCount) {
        throw ArgumentError('Conteo de billetes inválido.');
      }
      total += item.key * item.value;
      if (total > maxAmount) {
        throw ArgumentError('El conteo supera el límite permitido.');
      }
    }
    return total;
  }

  /// `variance = countedCash - expectedCash`
  static int variance(int counted, int expected) => counted - expected;

  static void _validateMoney(int amount) {
    if (amount < 0 || amount > maxAmount) {
      throw ArgumentError('Monto fuera del rango permitido.');
    }
  }
}
