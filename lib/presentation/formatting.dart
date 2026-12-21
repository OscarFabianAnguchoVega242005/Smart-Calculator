import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../domain/entities/shift.dart';

/// Formato monetario COP (sin decimales, locale es_CO).
final NumberFormat copFormat = NumberFormat.currency(
  locale: 'es_CO',
  symbol: r'$ ',
  decimalDigits: 0,
);

/// Agrupa una cadena de dígitos con punto de miles (es_CO): `120000` →
/// `120.000`. Solo recibe dígitos; no valida rangos.
String groupThousands(String digits) {
  final StringBuffer out = StringBuffer();
  for (int i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) {
      out.write('.');
    }
    out.write(digits[i]);
  }
  return out.toString();
}

/// Entero a texto con puntos de miles, sin símbolo (`1500000` → `1.500.000`).
String formatThousands(int value) {
  final String digits = value.abs().toString();
  return value < 0 ? '-${groupThousands(digits)}' : groupThousands(digits);
}

/// Inverso de [formatThousands]: quita los puntos y devuelve el entero, o
/// `null` si el texto no es un número válido.
int? parseThousands(String text) => int.tryParse(text.replaceAll('.', ''));

/// Agrupa cada número de un texto libre (para mostrar la expresión de la
/// calculadora sin alterar su valor interno).
String groupThousandsInText(String text) {
  return text.replaceAllMapped(
    RegExp(r'\d+'),
    (Match m) => groupThousands(m[0]!),
  );
}

/// Formatter de campos de monto: mientras se escribe, `120000` queda
/// `120.000`. Solo admite dígitos, quita ceros a la izquierda y limita la
/// cantidad de dígitos. Para leer el valor usa [parseThousands].
class ThousandsSeparatorFormatter extends TextInputFormatter {
  const ThousandsSeparatorFormatter({this.maxDigits = 10});

  /// 10 dígitos cubren el tope de 1.000.000.000 COP.
  final int maxDigits;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final String raw = newValue.text;
    final RegExp nonDigit = RegExp(r'[^0-9]');
    String digits = raw.replaceAll(nonDigit, '');
    if (digits.isEmpty) {
      return const TextEditingValue();
    }

    // Dígitos que había a la izquierda del cursor, para recolocarlo.
    final int cursor = newValue.selection.end < 0
        ? raw.length
        : newValue.selection.end.clamp(0, raw.length);
    int digitsBeforeCursor =
        raw.substring(0, cursor).replaceAll(nonDigit, '').length;

    final int originalLength = digits.length;
    digits = digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    digitsBeforeCursor -= originalLength - digits.length;
    if (digits.length > maxDigits) {
      digits = digits.substring(0, maxDigits);
    }
    digitsBeforeCursor = digitsBeforeCursor.clamp(0, digits.length);

    final String formatted = groupThousands(digits);
    int offset = 0;
    int seen = 0;
    while (offset < formatted.length && seen < digitsBeforeCursor) {
      if (formatted[offset] != '.') {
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

/// Resumen de cierre listo para copiar/compartir (WhatsApp).
///
/// Usa `*negrita*` compatible con WhatsApp y montos formateados COP.
String formatClosingSummary(ShiftSnapshot snapshot) {
  final String date =
      DateFormat('dd/MM/yyyy HH:mm', 'es_CO').format(snapshot.createdAt);
  final String difference = snapshot.varianceCop == 0
      ? 'Exacto'
      : '${copFormat.format(snapshot.varianceCop)}'
          ' (${snapshot.varianceCop > 0 ? 'sobra' : 'falta'})';

  final List<String> billLines = <String>[];
  for (final int denomination in denominations) {
    final int count = snapshot.noteCounts[denomination] ?? 0;
    if (count > 0) {
      billLines.add(
        '• ${copFormat.format(denomination)} × $count = '
        '${copFormat.format(denomination * count)}',
      );
    }
  }

  final StringBuffer buffer = StringBuffer()
    ..writeln('*CIERRE DE TURNO · Smart Calculator*')
    ..writeln(date)
    ..writeln()
    ..writeln('Fondo inicial: ${copFormat.format(snapshot.openingFloatCop)}')
    ..writeln('Ventas: ${copFormat.format(snapshot.salesCop)}')
    ..writeln('Compras: ${copFormat.format(snapshot.purchasesCop)}')
    ..writeln('Efectivo esperado: ${copFormat.format(snapshot.expectedCop)}')
    ..writeln('Efectivo contado: ${copFormat.format(snapshot.countedCop)}')
    ..writeln('Diferencia: $difference')
    ..writeln()
    ..writeln('Billetes:')
    ..writeln(
      billLines.isEmpty ? '• Sin billetes contados' : billLines.join('\n'),
    )
    ..writeln('Monedas/sencillo: ${copFormat.format(snapshot.coinsCop)}');
  return buffer.toString().trim();
}
