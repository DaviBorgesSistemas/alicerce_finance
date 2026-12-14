import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  CreditCardDraft draft({
    String name = 'Nubank Platinum',
    String lastFourDigits = '4321',
    int? closingDay = 5,
    int? dueDay = 15,
    Money limit = const Money.fromCents(1200000),
  }) => CreditCardDraft(
    name: name,
    lastFourDigits: lastFourDigits,
    closingDay: closingDay,
    dueDay: dueDay,
    limit: limit,
    colorHex: '#3a3a3a',
  );

  test('cartão completo pode ser salvo', () {
    expect(draft().problems(), isEmpty);
    expect(draft().billingDays, const BillingDays(closingDay: 5, dueDay: 15));
  });

  test('o final precisa ter exatamente 4 números', () {
    expect(draft(lastFourDigits: '123').problems().keys, [
      CreditCardField.lastFourDigits,
    ]);
    expect(draft(lastFourDigits: '12a4').problems().keys, [
      CreditCardField.lastFourDigits,
    ]);
  });

  test('dias de fechamento e vencimento entre 1 e 31', () {
    final problems = draft(closingDay: 0, dueDay: null).problems();

    expect(problems.keys, [CreditCardField.closingDay, CreditCardField.dueDay]);
  });

  test('nome obrigatório e limite não negativo', () {
    final problems = draft(
      name: '  ',
      limit: const Money.fromCents(-100),
    ).problems();

    expect(problems.keys, [CreditCardField.name, CreditCardField.limit]);
  });

  test('rascunho com problema não entrega os dias de cobrança', () {
    expect(() => draft(dueDay: 40).billingDays, throwsStateError);
  });
}
