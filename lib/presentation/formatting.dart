// ignore_for_file: deprecated_member_use
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../domain/entities/shift.dart';
import '../l10n/app_localizations.dart';

/// Formato monetario dinámico según la moneda configurada.
///
/// Los montos del dominio son enteros en unidades menores; aquí se
/// convierten a unidades principales **solo para mostrar** (nunca para
/// calcular), respetando símbolo, locale y dígitos decimales.
final Map<String, NumberFormat> _formatCache = <String, NumberFormat>{};

NumberFormat _amountFormat(CurrencyConfig config) {
  final String key =
      '${config.locale}|${config.symbol}|${config.decimalDigits}';
  return _formatCache.putIfAbsent(
    key,
    () => NumberFormat.currency(
      locale: config.locale,
      symbol: config.symbol,
      decimalDigits: config.decimalDigits,
    ),
  );
}

/// Formatea un monto en unidades menores con símbolo de la moneda:
/// COP `130000` → `$130.000`; USD `125050` → `US$1,250.50`.
String formatMoney(int amountMinor, CurrencyConfig config) {
  return _amountFormat(config).format(amountMinor / config.factor);
}

/// Separadores (miles, decimal) de un locale, derivados de `intl`:
/// es_CO → `.` y `,` · en_US/es_MX → `,` y `.`.
(String, String) _separatorsForLocale(String locale) {
  final String sample = NumberFormat.decimalPattern(locale).format(1234567.89);
  int decIndex = -1;
  for (int i = sample.length - 1; i >= 0; i--) {
    final String ch = sample[i];
    if (ch == '.' || ch == ',') {
      decIndex = i;
      break;
    }
  }
  if (decIndex < 0) return (',', '.');
  final String decSep = sample[decIndex];
  final String intPart = sample.substring(0, decIndex);
  String thouSep = decSep == ',' ? '.' : ',';
  for (int i = 0; i < intPart.length; i++) {
    final String ch = intPart[i];
    if (ch == '.' || ch == ',') {
      thouSep = ch;
      break;
    }
  }
  return (thouSep, decSep);
}

/// Agrupa una cadena de dígitos con el separador de miles dado.
String groupThousands(String digits, [String separator = '.']) {
  final StringBuffer out = StringBuffer();
  for (int i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) {
      out.write(separator);
    }
    out.write(digits[i]);
  }
  return out.toString();
}

/// Unidades menores → texto en unidades principales agrupado, sin símbolo:
/// COP `120000` → `120.000`; USD `125050` → `1,250.50`.
String minorToMajorText(int amountMinor, CurrencyConfig config) {
  final (String thouSep, String decSep) = _separatorsForLocale(config.locale);
  final bool negative = amountMinor < 0;
  final int absolute = amountMinor.abs();
  final String grouped = groupThousands(
    (absolute ~/ config.factor).toString(),
    thouSep,
  );
  final String body = config.decimalDigits == 0
      ? grouped
      : '$grouped$decSep${(absolute % config.factor).toString().padLeft(config.decimalDigits, '0')}';
  return negative ? '-$body' : body;
}

/// Agrupa cada número (en unidades menores) de un texto libre, para mostrar
/// la expresión de la calculadora sin alterar su valor interno.
String groupMinorInText(String text, CurrencyConfig config) {
  return text.replaceAllMapped(RegExp(r'\d+'), (Match m) {
    final int? minor = int.tryParse(m[0]!);
    return minor == null ? m[0]! : minorToMajorText(minor, config);
  });
}

/// Inverso de [minorToMajorText] / del formatter: texto en unidades
/// principales (agrupado o no) → entero en unidades menores, o `null` si
/// el texto no es un monto válido para la moneda. Sin `double`.
int? parseAmount(String text, CurrencyConfig config) {
  final (String thouSep, String decSep) = _separatorsForLocale(config.locale);
  String t = text.trim().replaceAll(thouSep, '');
  if (t.startsWith(config.symbol)) {
    t = t.substring(config.symbol.length).trim();
  }
  bool negative = false;
  if (t.startsWith('-')) {
    negative = true;
    t = t.substring(1).trim();
  }
  if (t.isEmpty) return null;
  final List<String> parts = t.split(decSep);
  if (parts.length > 2) return null;
  final String intPart = parts[0];
  final String fracPart = parts.length == 2 ? parts[1] : '';
  if (!RegExp(r'^\d*$').hasMatch(intPart) ||
      !RegExp(r'^\d*$').hasMatch(fracPart)) {
    return null;
  }
  if (fracPart.length > config.decimalDigits) return null;
  if (intPart.isEmpty && fracPart.isEmpty) return null;
  final int major = intPart.isEmpty ? 0 : int.parse(intPart);
  final int frac = fracPart.isEmpty
      ? 0
      : int.parse(fracPart.padRight(config.decimalDigits, '0'));
  final int minor = major * config.factor + frac;
  return negative ? -minor : minor;
}

/// Formatter de campos de monto: agrupa miles mientras se escribe y admite
/// el separador decimal de la región (`120000` → `120.000` en COP;
/// `1250.5` → `1,250.50` en USD). Para leer el valor usa [parseAmount].
class ThousandsSeparatorFormatter extends TextInputFormatter {
  const ThousandsSeparatorFormatter({
    required this.decimalDigits,
    this.thousandsSeparator = ',',
    this.decimalSeparator = '.',
    this.maxIntDigits = 10,
  });

  /// Atajo desde la configuración de moneda (separadores según su locale).
  factory ThousandsSeparatorFormatter.forConfig(CurrencyConfig config) {
    final (String thouSep, String decSep) = _separatorsForLocale(config.locale);
    return ThousandsSeparatorFormatter(
      decimalDigits: config.decimalDigits,
      thousandsSeparator: thouSep,
      decimalSeparator: decSep,
    );
  }

  final int decimalDigits;
  final String thousandsSeparator;
  final String decimalSeparator;
  final int maxIntDigits;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final String raw = newValue.text;
    final RegExp nonDigit = RegExp(r'[^0-9]');
    final bool hasDecimalSep =
        decimalDigits > 0 && raw.contains(decimalSeparator);
    final int sepIndex = hasDecimalSep ? raw.indexOf(decimalSeparator) : -1;
    final String intRaw = sepIndex >= 0 ? raw.substring(0, sepIndex) : raw;
    final String fracRaw = sepIndex >= 0 ? raw.substring(sepIndex + 1) : '';

    String intDigits = intRaw.replaceAll(nonDigit, '');
    String fracDigits = fracRaw.replaceAll(nonDigit, '');
    if (intDigits.isEmpty && fracDigits.isEmpty) {
      return const TextEditingValue();
    }

    final int cursor = newValue.selection.end < 0
        ? raw.length
        : newValue.selection.end.clamp(0, raw.length);
    int digitsBeforeCursor =
        raw.substring(0, cursor).replaceAll(nonDigit, '').length;

    final int originalIntLength = intDigits.length;
    intDigits = intDigits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (intDigits.isEmpty && fracDigits.isNotEmpty) {
      intDigits = '0';
    }
    final int strippedZeros = originalIntLength - intDigits.length;
    digitsBeforeCursor -= strippedZeros;
    if (intDigits.length > maxIntDigits) {
      digitsBeforeCursor -= intDigits.length - maxIntDigits;
      intDigits = intDigits.substring(0, maxIntDigits);
    }
    if (fracDigits.length > decimalDigits) {
      digitsBeforeCursor -= fracDigits.length - decimalDigits;
      fracDigits = fracDigits.substring(0, decimalDigits);
    }
    digitsBeforeCursor = digitsBeforeCursor.clamp(
      0,
      intDigits.length + fracDigits.length,
    );

    final String formatted = groupThousands(intDigits, thousandsSeparator) +
        (hasDecimalSep ? '$decimalSeparator$fracDigits' : '');
    int offset = 0;
    int seen = 0;
    while (offset < formatted.length && seen < digitsBeforeCursor) {
      final String ch = formatted[offset];
      if (ch != thousandsSeparator && ch != decimalSeparator) {
        seen++;
      }
      offset++;
    }
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}

/// Movimientos de [kind] que justifican el total del cierre, en orden
/// cronológico. Vacío en cierres viejos, que solo guardaban totales.
List<LedgerEntry> closingEntries(ShiftSnapshot snapshot, EntryKind kind) =>
    snapshot.entries.where((LedgerEntry e) => e.kind == kind).toList()
      ..sort((LedgerEntry a, LedgerEntry b) {
        final int byTime = a.createdAt.compareTo(b.createdAt);
        return byTime != 0 ? byTime : a.id.compareTo(b.id);
      });

/// Nota del movimiento, o "Venta rápida"/"Compra rápida" si no tiene.
String closingEntryLabel(LedgerEntry e, AppLocalizations l10n) {
  final String note = e.note.trim();
  if (note.isNotEmpty) return note;
  return e.kind == EntryKind.sale ? l10n.ventaRapida : l10n.compraRapida;
}

/// Resumen de cierre listo para copiar/compartir (WhatsApp), en la moneda
/// con la que se cerró el turno.
///
/// Usa `*negrita*` compatible con WhatsApp y montos formateados.
String formatClosingSummary(ShiftSnapshot snapshot, AppLocalizations l10n) {
  final CurrencyConfig config = snapshot.currency;
  final String date = DateFormat(
    'dd/MM/yyyy HH:mm',
    config.locale,
  ).format(snapshot.createdAt);
  final String difference = snapshot.variance == 0
      ? l10n.exacto
      : '${formatMoney(snapshot.variance, config)}'
          ' (${snapshot.variance > 0 ? l10n.sobra : l10n.falta})';

  String detailLines(EntryKind kind) => closingEntries(snapshot, kind)
      .map(
        (LedgerEntry e) =>
            '• ${closingEntryLabel(e, l10n)}: ${formatMoney(e.amount, config)}',
      )
      .join('\n');

  // Orden fijo del resumen compartido: base inicial, ventas (con su
  // detalle), contado, compras (con su detalle) y diferencia. Sin
  // desglose de billetes ni efectivo suelto.
  final String salesDetail = detailLines(EntryKind.sale);
  final String purchasesDetail = detailLines(EntryKind.purchase);
  final StringBuffer buffer = StringBuffer()
    ..writeln(l10n.resumenTitulo)
    ..writeln(date)
    ..writeln()
    ..writeln(
      l10n.resumenFondo(formatMoney(snapshot.openingFloat, config)),
    )
    ..writeln(l10n.resumenVentas(formatMoney(snapshot.sales, config)));
  if (salesDetail.isNotEmpty) {
    buffer.writeln(salesDetail);
  }
  buffer
    ..writeln(l10n.resumenContado(formatMoney(snapshot.counted, config)))
    ..writeln(l10n.resumenCompras(formatMoney(snapshot.purchases, config)));
  if (purchasesDetail.isNotEmpty) {
    buffer.writeln(purchasesDetail);
  }
  buffer.writeln(l10n.resumenDiferencia(difference));
  return buffer.toString().trim();
}
