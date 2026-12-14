import 'package:alicerce_data/src/importacao/statement_values.dart';
import 'package:test/test.dart';

void main() {
  group('parseStatementAmount', () {
    test('lê o formato brasileiro e o internacional', () {
      expect(parseStatementAmount('1.234,56')?.cents, 123456);
      expect(parseStatementAmount('1,234.56')?.cents, 123456);
      expect(parseStatementAmount('25.00')?.cents, 2500);
      expect(parseStatementAmount('25,5')?.cents, 2550);
      expect(parseStatementAmount('0,07')?.cents, 7);
      expect(parseStatementAmount('25')?.cents, 2500);
    });

    test('três dígitos depois do separador são milhar', () {
      expect(parseStatementAmount('1.234')?.cents, 123400);
      expect(parseStatementAmount('1,234,567')?.cents, 123456700);
    });

    test('entende sinal, parênteses e "R\$"', () {
      expect(parseStatementAmount('-25,00')?.cents, -2500);
      expect(parseStatementAmount('R\$ -1.234,56')?.cents, -123456);
      expect(parseStatementAmount('(25,00)')?.cents, -2500);
      expect(parseStatementAmount('+10,00')?.cents, 1000);
      expect(parseStatementAmount('−25,00')?.cents, -2500);
    });

    test('texto que não é valor devolve null', () {
      expect(parseStatementAmount(''), isNull);
      expect(parseStatementAmount('abc'), isNull);
      expect(parseStatementAmount('12,3456'), isNull);
      expect(parseStatementAmount('-'), isNull);
    });
  });

  group('parseStatementDate', () {
    test('lê dia/mês/ano e ano-mês-dia, com ou sem hora', () {
      expect(parseStatementDate('05/12/2026'), DateTime(2026, 12, 5));
      expect(parseStatementDate('05-12-2026'), DateTime(2026, 12, 5));
      expect(parseStatementDate('2026-12-05'), DateTime(2026, 12, 5));
      expect(parseStatementDate('2026-12-05 10:30:00'), DateTime(2026, 12, 5));
    });

    test('data que não existe devolve null', () {
      expect(parseStatementDate('31/02/2026'), isNull);
      expect(parseStatementDate('13/13/2026'), isNull);
      expect(parseStatementDate('ontem'), isNull);
    });
  });

  test('tidyStatementText tira espaços repetidos e das pontas', () {
    expect(tidyStatementText('  PADARIA   PAO  QUENTE '), 'PADARIA PAO QUENTE');
  });
}
