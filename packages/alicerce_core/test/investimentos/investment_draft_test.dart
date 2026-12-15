import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  test('pede o produto e a instituição', () {
    final draft = InvestmentDraft(accountId: null, product: '   ');

    expect(draft.problems().keys, [
      InvestmentField.product,
      InvestmentField.account,
    ]);
  });

  test('tira os espaços do nome do produto', () {
    final draft = InvestmentDraft(accountId: 'a', product: '  CDB 110% CDI ');

    expect(draft.product, 'CDB 110% CDI');
    expect(draft.isValid, isTrue);
  });

  test('o saldo não pode ser negativo', () {
    final draft = InvestmentDraft(
      accountId: 'a',
      product: 'CDB',
      balance: const Money.fromCents(-1),
    );

    expect(draft.problems().keys, [InvestmentField.balance]);
  });

  test('os códigos gravados voltam para o mesmo objetivo e classe', () {
    for (final goal in InvestmentGoal.values) {
      expect(InvestmentGoal.fromCode(goal.code), goal);
    }
    for (final assetClass in AssetClass.values) {
      expect(AssetClass.fromLabel(assetClass.label), assetClass);
    }
    expect(AssetClass.fromLabel('algo novo'), AssetClass.other);
  });
}
