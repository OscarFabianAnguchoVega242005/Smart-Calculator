import 'package:flutter_test/flutter_test.dart';
import 'package:smart_calculator/domain/entities/shift.dart';

void main() {
  group('Reconciliation.expected', () {
    test(
        'float vacío y sin movimientos da cero',
        () => expect(
            Reconciliation.expected(openingFloat: 0, sales: 0, purchases: 0),
            0));
    test(
        'suma ventas al fondo',
        () => expect(
            Reconciliation.expected(
                openingFloat: 50000, sales: 12000, purchases: 0),
            62000));
    test(
        'permite compras mayores que el fondo y retorna saldo negativo',
        () => expect(
            Reconciliation.expected(
                openingFloat: 1000, sales: 0, purchases: 1500),
            -500));
    test(
        'rechaza valores monetarios inválidos',
        () => expect(
            () => Reconciliation.expected(
                openingFloat: -1, sales: 0, purchases: 0),
            throwsArgumentError));
  });
  test(
      'actualiza conteo de billetes usando cantidades enteras',
      () => expect(
          Reconciliation.counted(<int, int>{2000: 2, 50000: 1, 100000: 0}, 500,
              CurrencyConfig.cop.denominations),
          54500));
  test(
      'rechaza denominación ajena al COP definido',
      () => expect(
          () => Reconciliation.counted(
              <int, int>{1000: 1}, 0, CurrencyConfig.cop.denominations),
          throwsArgumentError));
  test(
      'limita conteos excesivos',
      () => expect(
          () => Reconciliation.counted(<int, int>{2000: maxNoteCount + 1}, 0,
              CurrencyConfig.cop.denominations),
          throwsArgumentError));
  test(
      'conteo en unidades menores con otra moneda (USD)',
      () => expect(
            Reconciliation.counted(
              <int, int>{100: 2, 500: 1},
              50,
              CurrencyConfig.usd.denominations,
            ),
            750,
          ));
}
