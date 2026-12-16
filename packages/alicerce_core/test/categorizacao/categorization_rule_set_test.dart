import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

CategorizationRule rule(
  String id,
  MatchType matchType,
  String pattern,
  String categoryId,
) => CategorizationRule(
  id: id,
  field: MatchField.description,
  matchType: matchType,
  pattern: pattern,
  categoryId: categoryId,
);

void main() {
  group('MatchType.matches', () {
    test('"contém" acha o texto em qualquer parte', () {
      expect(MatchType.contains.matches('compra ifood sp', 'ifood'), isTrue);
      expect(MatchType.contains.matches('compra uber', 'ifood'), isFalse);
    });

    test('"começa com" só acha o texto no início', () {
      expect(MatchType.startsWith.matches('ifood sp', 'ifood'), isTrue);
      expect(MatchType.startsWith.matches('compra ifood', 'ifood'), isFalse);
    });

    test('"é igual a" exige o texto inteiro', () {
      expect(MatchType.exact.matches('ifood', 'ifood'), isTrue);
      expect(MatchType.exact.matches('ifood sp', 'ifood'), isFalse);
    });

    test('o valor gravado volta ao mesmo tipo', () {
      for (final type in MatchType.values) {
        expect(MatchType.fromStoredValue(type.storedValue), type);
      }
      expect(() => MatchType.fromStoredValue('regex'), throwsArgumentError);
    });
  });

  group('CategorizationRuleSet.categoryIdFor', () {
    test('ignora acento e maiúsculas no texto do extrato', () {
      final rules = CategorizationRuleSet([
        rule('1', MatchType.contains, 'padaria', 'padaria-cat'),
      ]);

      expect(
        rules.categoryIdFor(description: 'PADARIA PÃO QUENTE'),
        'padaria-cat',
      );
    });

    test(
      'uma regra vale tanto para o estabelecimento quanto para a descrição',
      () {
        final rules = CategorizationRuleSet([
          rule('1', MatchType.contains, 'ifood', 'comida'),
        ]);

        expect(
          rules.categoryIdFor(merchant: 'iFood', description: 'Pedido 123'),
          'comida',
        );
      },
    );

    test('sem regra que combine, devolve nulo', () {
      final rules = CategorizationRuleSet([
        rule('1', MatchType.startsWith, 'uber', 'transporte'),
      ]);

      expect(rules.categoryIdFor(description: 'Compra Uber Eats'), isNull);
    });

    test(
      'texto igual vale mais que "começa com", que vale mais que "contém"',
      () {
        final rules = CategorizationRuleSet([
          rule('1', MatchType.contains, 'uber', 'contem'),
          rule('2', MatchType.startsWith, 'uber', 'comeca'),
          rule('3', MatchType.exact, 'uber', 'igual'),
        ]);

        expect(rules.categoryIdFor(description: 'Uber'), 'igual');
        expect(rules.categoryIdFor(description: 'Uber *trip'), 'comeca');
        expect(rules.categoryIdFor(description: 'Pgto Uber'), 'contem');
      },
    );

    test('no mesmo tipo, o texto maior (mais específico) vale mais', () {
      final rules = CategorizationRuleSet([
        rule('1', MatchType.contains, 'uber', 'transporte'),
        rule('2', MatchType.contains, 'uber eats', 'restaurante'),
      ]);

      expect(rules.categoryIdFor(description: 'UBER EATS SP'), 'restaurante');
    });

    test('no empate total, vale a primeira regra dada', () {
      final rules = CategorizationRuleSet([
        rule('1', MatchType.contains, 'loja', 'a'),
        rule('2', MatchType.contains, 'casa', 'b'),
      ]);

      expect(rules.categoryIdFor(description: 'loja da casa'), 'a');
    });
  });

  group('CategorizationRuleDraft', () {
    test('normaliza o texto digitado', () {
      final draft = CategorizationRuleDraft(
        text: '  Padaria   PÃO Quente ',
        matchType: MatchType.contains,
        categoryId: 'c1',
      );

      expect(draft.pattern, 'padaria pao quente');
      expect(draft.isValid, isTrue);
    });

    test('pede o texto e a categoria', () {
      final draft = CategorizationRuleDraft(
        text: '   ',
        matchType: MatchType.exact,
        categoryId: null,
      );

      expect(draft.problems().keys, {
        CategorizationRuleField.text,
        CategorizationRuleField.category,
      });
    });

    test('"contém" e "começa com" recusam texto de menos de 3 letras', () {
      for (final type in [MatchType.contains, MatchType.startsWith]) {
        final draft = CategorizationRuleDraft(
          text: 'ab',
          matchType: type,
          categoryId: 'c1',
        );
        expect(draft.problems().keys, [CategorizationRuleField.text]);
      }
    });

    test('"é igual a" aceita texto curto', () {
      final draft = CategorizationRuleDraft(
        text: 'ab',
        matchType: MatchType.exact,
        categoryId: 'c1',
      );

      expect(draft.isValid, isTrue);
    });

    test('recusa texto maior que o limite', () {
      final draft = CategorizationRuleDraft(
        text: 'a' * (CategorizationRuleDraft.maxPatternLength + 1),
        matchType: MatchType.contains,
        categoryId: 'c1',
      );

      expect(draft.problems().keys, [CategorizationRuleField.text]);
    });
  });
}
