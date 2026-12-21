import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_calculator/domain/entities/shift.dart';
import 'package:smart_calculator/presentation/formatting.dart';

void main() {
  group('minorToMajorText / parseAmount', () {
    test('COP (0 decimales): ida y vuelta con punto de miles', () {
      expect(minorToMajorText(120000, CurrencyConfig.cop), '120.000');
      expect(minorToMajorText(0, CurrencyConfig.cop), '0');
      expect(parseAmount('120.000', CurrencyConfig.cop), 120000);
      expect(parseAmount('120000', CurrencyConfig.cop), 120000);
      expect(parseAmount('1.500.000', CurrencyConfig.cop), 1500000);
    });

    test('USD (2 decimales): coma de miles y punto decimal', () {
      expect(minorToMajorText(125050, CurrencyConfig.usd), '1,250.50');
      expect(minorToMajorText(5, CurrencyConfig.usd), '0.05');
      expect(parseAmount('1,250.50', CurrencyConfig.usd), 125050);
      expect(parseAmount('1250.5', CurrencyConfig.usd), 125050);
      expect(parseAmount('25', CurrencyConfig.usd), 2500);
    });

    test('negativos conservan el signo', () {
      expect(minorToMajorText(-2500, CurrencyConfig.cop), '-2.500');
      expect(parseAmount('-2.500', CurrencyConfig.cop), -2500);
    });

    test('inválidos devuelven null', () {
      expect(parseAmount('', CurrencyConfig.cop), isNull);
      expect(parseAmount('abc', CurrencyConfig.cop), isNull);
      expect(parseAmount('1.2.3', CurrencyConfig.usd), isNull);
      // Más decimales que los de la moneda: inválido, no redondea.
      expect(parseAmount('1.234', CurrencyConfig.usd), isNull);
      // En COP el separador decimal no aplica.
      expect(parseAmount('1,5', CurrencyConfig.cop), isNull);
    });

    test('ida y vuelta conserva el entero en ambas monedas', () {
      for (final CurrencyConfig c in <CurrencyConfig>[
        CurrencyConfig.cop,
        CurrencyConfig.usd,
        CurrencyConfig.mxn,
      ]) {
        for (final int v in <int>[0, 7, 999, 120000, 100000000]) {
          expect(parseAmount(minorToMajorText(v, c), c), v);
        }
      }
    });
  });

  test('formatMoney usa símbolo y decimales de la configuración', () {
    expect(formatMoney(130000, CurrencyConfig.cop), contains('130.000'));
    expect(formatMoney(125050, CurrencyConfig.usd), contains('1,250.50'));
    expect(formatMoney(125050, CurrencyConfig.usd), contains('US'));
  });

  group('groupMinorInText', () {
    test('agrupa cada número sin tocar operadores ni texto', () {
      expect(
        groupMinorInText('120000 + 5000 =', CurrencyConfig.cop),
        '120.000 + 5.000 =',
      );
      expect(
        groupMinorInText('125050', CurrencyConfig.usd),
        '1,250.50',
      );
      expect(
        groupMinorInText('No se puede dividir por cero', CurrencyConfig.cop),
        'No se puede dividir por cero',
      );
    });
  });

  group('ThousandsSeparatorFormatter', () {
    TextEditingValue edit(
      ThousandsSeparatorFormatter formatter,
      String newText, {
      int? cursor,
    }) {
      return formatter.formatEditUpdate(
        const TextEditingValue(),
        TextEditingValue(
          text: newText,
          selection: TextSelection.collapsed(offset: cursor ?? newText.length),
        ),
      );
    }

    test('COP: agrupa miles sin decimales', () {
      final ThousandsSeparatorFormatter f =
          ThousandsSeparatorFormatter.forConfig(CurrencyConfig.cop);
      final TextEditingValue out = edit(f, '120000');
      expect(out.text, '120.000');
      expect(out.selection.baseOffset, 7);
      expect(edit(f, '000120').text, '120');
      expect(edit(f, '12a0b0').text, '1.200');
      expect(edit(f, '').text, '');
      expect(edit(f, '12345678901').text, '1.234.567.890');
    });

    test('USD: admite punto decimal y limita decimales', () {
      final ThousandsSeparatorFormatter f =
          ThousandsSeparatorFormatter.forConfig(CurrencyConfig.usd);
      expect(edit(f, '1250.5').text, '1,250.5');
      expect(edit(f, '1250.567').text, '1,250.56');
      expect(parseAmount(edit(f, '1250.5').text, CurrencyConfig.usd), 125050);
    });

    test('edición en medio conserva posición del cursor', () {
      final ThousandsSeparatorFormatter f =
          ThousandsSeparatorFormatter.forConfig(CurrencyConfig.cop);
      final TextEditingValue out = edit(f, '129.000', cursor: 3);
      expect(out.text, '129.000');
      expect(out.selection.baseOffset, 3);
    });
  });
}
