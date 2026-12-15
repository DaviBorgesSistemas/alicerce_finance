import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  Money reais(int cents) => Money.fromCents(cents);

  group('contas aceitas', () {
    test('marmita vezes dias úteis', () {
      expect(evaluateAmountExpression('20*21'), reais(42000));
    });

    test('número sozinho no formato brasileiro', () {
      expect(evaluateAmountExpression('1.234,56'), reais(123456));
    });

    test('prefixo R\$ e espaços são ignorados', () {
      expect(evaluateAmountExpression(r'R$ 270 * 4'), reais(108000));
    });

    test('multiplicação e divisão vêm antes de soma e subtração', () {
      expect(evaluateAmountExpression('100+50*2'), reais(20000));
    });

    test('parênteses mudam a ordem', () {
      expect(evaluateAmountExpression('(50+30)*4'), reais(32000));
    });

    test('decimais com vírgula', () {
      expect(evaluateAmountExpression('12,50*2'), reais(2500));
    });

    test('a divisão é exata até o fim: 100/3*3 dá 100', () {
      expect(evaluateAmountExpression('100/3*3'), reais(10000));
    });

    test('o resultado é arredondado ao centavo', () {
      expect(evaluateAmountExpression('100/3'), reais(3333));
      expect(evaluateAmountExpression('0,125*1'), reais(13));
    });

    test('sinal de menos no começo', () {
      expect(evaluateAmountExpression('-10+30'), reais(2000));
    });
  });

  group('contas recusadas', () {
    for (final text in [
      '',
      'abc',
      '20*',
      '*20',
      '(20+1',
      '20+1)',
      '1.5',
      '1,23456',
      '10/0',
      '10 % 3',
    ]) {
      test('"$text"', () => expect(evaluateAmountExpression(text), isNull));
    }

    test('texto longo demais', () {
      expect(evaluateAmountExpression('1+' * 40), isNull);
    });
  });
}
