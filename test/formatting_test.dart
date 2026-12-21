import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_calculator/presentation/formatting.dart';

void main() {
  group('groupThousands / formatThousands / parseThousands', () {
    test('agrupa con punto de miles', () {
      expect(groupThousands('120000'), '120.000');
      expect(groupThousands('500'), '500');
      expect(groupThousands(''), '');
      expect(groupThousands('1000000000'), '1.000.000.000');
    });

    test('formatThousands maneja cero y negativos', () {
      expect(formatThousands(1500000), '1.500.000');
      expect(formatThousands(0), '0');
      expect(formatThousands(-2500), '-2.500');
    });

    test('parseThousands es el inverso', () {
      expect(parseThousands('120.000'), 120000);
      expect(parseThousands('1.500.000'), 1500000);
      expect(parseThousands('500'), 500);
      expect(parseThousands(''), isNull);
      expect(parseThousands('abc'), isNull);
    });

    test('ida y vuelta conserva el entero', () {
      for (final int value in <int>[0, 7, 999, 1000, 120000, 1000000000]) {
        expect(parseThousands(formatThousands(value)), value);
      }
    });
  });

  group('groupThousandsInText', () {
    test('agrupa cada número sin tocar operadores ni texto', () {
      expect(groupThousandsInText('120000 + 5000 ='), '120.000 + 5.000 =');
      expect(groupThousandsInText('-500'), '-500');
      expect(
        groupThousandsInText('No se puede dividir por cero'),
        'No se puede dividir por cero',
      );
    });
  });

  group('ThousandsSeparatorFormatter', () {
    const ThousandsSeparatorFormatter formatter = ThousandsSeparatorFormatter();

    TextEditingValue edit(String newText, {int? cursor}) {
      return formatter.formatEditUpdate(
        const TextEditingValue(),
        TextEditingValue(
          text: newText,
          selection: TextSelection.collapsed(offset: cursor ?? newText.length),
        ),
      );
    }

    test('agrupa al escribir y pone el cursor al final', () {
      final TextEditingValue out = edit('120000');
      expect(out.text, '120.000');
      expect(out.selection.baseOffset, 7);
    });

    test('quita ceros a la izquierda', () {
      expect(edit('000120').text, '120');
    });

    test('descarta letras y símbolos', () {
      expect(edit('12a0b0').text, '1.200');
    });

    test('limita a 10 dígitos', () {
      expect(edit('12345678901').text, '1.234.567.890');
    });

    test('vacío queda vacío', () {
      expect(edit('').text, '');
      expect(edit('abc').text, '');
    });

    test('edición en medio conserva posición del cursor', () {
      final TextEditingValue out = edit('129.000', cursor: 3);
      expect(out.text, '129.000');
      expect(out.selection.baseOffset, 3);
    });

    test('el valor parseado coincide con los dígitos escritos', () {
      for (final String raw in <String>['0', '7', '120000', '9999999999']) {
        expect(parseThousands(edit(raw).text), int.parse(raw));
      }
    });
  });
}
