import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  group('Money.tryParse lê o formato brasileiro', () {
    final cases = {
      '1.234,56': 123456,
      '1234,56': 123456,
      'R\$ 1.234,56': 123456,
      '-12,5': -1250,
      '3': 300,
      '0,07': 7,
      '1.000.000': 100000000,
    };
    cases.forEach((text, cents) {
      test('"$text" = $cents centavos', () {
        expect(Money.tryParse(text), Money.fromCents(cents));
      });
    });

    for (final invalid in ['', 'abc', '1,234', '12.34', '1.23,00', '--1']) {
      test('"$invalid" é inválido', () {
        expect(Money.tryParse(invalid), isNull);
      });
    }
  });

  test('soma, subtração e sinal', () {
    final salario = Money.fromCents(850000);
    final mercado = Money.fromCents(-45990);

    expect(salario + mercado, Money.fromCents(804010));
    expect(salario - Money.fromCents(10000), Money.fromCents(840000));
    expect(-mercado, Money.fromCents(45990));
    expect(mercado.isNegative, isTrue);
    expect(mercado.abs(), Money.fromCents(45990));
  });

  test('soma de uma lista vazia é zero', () {
    expect(Money.sum([]), Money.zero);
    expect(
      Money.sum([Money.fromCents(100), Money.fromCents(-30)]),
      Money.fromCents(70),
    );
  });

  group('splitInto', () {
    test('R\$ 100,00 em 3 parcelas: o centavo que sobra vai na primeira', () {
      expect(Money.fromCents(10000).splitInto(3), [
        Money.fromCents(3334),
        Money.fromCents(3333),
        Money.fromCents(3333),
      ]);
    });

    test('compra parcelada negativa mantém o sinal e a soma exata', () {
      final parcelas = Money.fromCents(-100001).splitInto(4);

      expect(parcelas.every((parcela) => parcela.isNegative), isTrue);
      expect(Money.sum(parcelas), Money.fromCents(-100001));
    });

    test('zero parcelas é erro', () {
      expect(() => Money.fromCents(100).splitInto(0), throwsArgumentError);
    });
  });

  group('dividedBy (médias)', () {
    test('R\$ 100,00 em 3 meses dá R\$ 33,33 por mês', () {
      expect(Money.fromCents(10000).dividedBy(3), Money.fromCents(3333));
    });

    test('meio centavo arredonda para longe do zero', () {
      expect(Money.fromCents(5).dividedBy(2), Money.fromCents(3));
      expect(Money.fromCents(-5).dividedBy(2), Money.fromCents(-3));
    });

    test('divisor zero é erro', () {
      expect(() => Money.fromCents(100).dividedBy(0), throwsArgumentError);
    });
  });

  group('percentage (pontos-base)', () {
    test('4,00% de R\$ 1.000,00 = R\$ 40,00', () {
      expect(Money.fromCents(100000).percentage(400), Money.fromCents(4000));
    });

    test('meio centavo arredonda para longe do zero', () {
      // 0,50% de 101 centavos = 0,505 centavo, que arredonda para 1.
      expect(Money.fromCents(101).percentage(50), Money.fromCents(1));
      expect(Money.fromCents(-101).percentage(50), Money.fromCents(-1));
    });
  });

  test('comparação e igualdade', () {
    expect(Money.fromCents(100) > Money.fromCents(99), isTrue);
    expect(Money.fromCents(100), Money.fromCents(100));
    expect({Money.fromCents(5), Money.fromCents(5)}, hasLength(1));
  });

  test('toString para depuração', () {
    expect(Money.fromCents(-123456).toString(), '-R\$ 1234,56');
    expect(Money.fromCents(7).toString(), 'R\$ 0,07');
  });
}
