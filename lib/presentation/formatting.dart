import 'package:intl/intl.dart';

import '../domain/entities/shift.dart';

/// Formato monetario COP (sin decimales, locale es_CO).
final NumberFormat copFormat = NumberFormat.currency(
  locale: 'es_CO',
  symbol: r'$ ',
  decimalDigits: 0,
);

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
