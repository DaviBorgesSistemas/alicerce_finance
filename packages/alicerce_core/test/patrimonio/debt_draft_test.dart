import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  test('uma dívida só com a descrição já pode ser salva', () {
    final draft = DebtDraft(name: '  Financiamento do carro  ');

    expect(draft.isValid, isTrue);
    expect(draft.name, 'Financiamento do carro');
  });

  test('sem descrição não salva', () {
    expect(DebtDraft(name: '   ').problems().keys, [DebtField.name]);
  });

  test('valores negativos e dia fora de 1 a 31 são problemas', () {
    final draft = DebtDraft(
      name: 'Empréstimo',
      balance: const Money.fromCents(-1),
      installment: const Money.fromCents(-1),
      remainingInstallments: -1,
      dueDay: 32,
    );

    expect(draft.problems().keys, {
      DebtField.balance,
      DebtField.installment,
      DebtField.remainingInstallments,
      DebtField.dueDay,
    });
  });

  test('os dias 1 e 31 valem', () {
    expect(DebtDraft(name: 'A', dueDay: 1).isValid, isTrue);
    expect(DebtDraft(name: 'A', dueDay: 31).isValid, isTrue);
    expect(DebtDraft(name: 'A', dueDay: 0).isValid, isFalse);
  });

  test('a parcela só entra na agenda com valor e dia de vencimento', () {
    Debt debt({int installmentCents = 0, int? dueDay}) => Debt(
      id: 'd',
      type: DebtType.financing,
      name: 'Carro',
      institution: '',
      balance: const Money.fromCents(100),
      installment: Money.fromCents(installmentCents),
      dueDay: dueDay,
    );

    expect(debt(installmentCents: 89000, dueDay: 10).isInAgenda, isTrue);
    expect(debt(installmentCents: 89000).isInAgenda, isFalse);
    expect(debt(dueDay: 10).isInAgenda, isFalse);
  });
}
