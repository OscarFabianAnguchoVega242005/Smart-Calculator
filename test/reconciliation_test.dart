import 'package:flutter_test/flutter_test.dart';
import 'package:smart_calculator/domain/entities/shift.dart';

void main() {
  group('Reconciliation.expected', () {
    test(
        'float vacío y sin movimientos da cero',
        () => expect(
            Reconciliation.expected(
                openingFloatCop: 0, salesCop: 0, purchasesCop: 0),
            0));
    test(
        'suma ventas al fondo',
        () => expect(
            Reconciliation.expected(
                openingFloatCop: 50000, salesCop: 12000, purchasesCop: 0),
            62000));
    test(
        'permite compras mayores que el fondo y retorna saldo negativo',
        () => expect(
            Reconciliation.expected(
                openingFloatCop: 1000, salesCop: 0, purchasesCop: 1500),
            -500));
    test(
        'rechaza valores monetarios inválidos',
        () => expect(
            () => Reconciliation.expected(
                openingFloatCop: -1, salesCop: 0, purchasesCop: 0),
            throwsArgumentError));
  });
  test(
      'actualiza conteo de billetes usando cantidades enteras',
      () => expect(
          Reconciliation.counted(<int, int>{2000: 2, 50000: 1, 100000: 0}, 500),
          54500));
  test(
      'rechaza denominación ajena al COP definido',
      () => expect(() => Reconciliation.counted(<int, int>{1000: 1}, 0),
          throwsArgumentError));
  test(
      'limita conteos excesivos',
      () => expect(
          () => Reconciliation.counted(<int, int>{2000: maxNoteCount + 1}, 0),
          throwsArgumentError));
}
