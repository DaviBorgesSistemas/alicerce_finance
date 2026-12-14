import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  // Fecha dia 5, vence dia 15: a fatura de janeiro vai de 06/12 a 05/01.
  final cycle = BillingDays(closingDay: 5, dueDay: 15).cycleOf(Month(2027, 1));

  CardStatement statement({
    required int chargedCents,
    int paidCents = 0,
    required DateTime today,
  }) => CardStatement(
    cycle: cycle,
    charged: Money.fromCents(chargedCents),
    paid: Money.fromCents(paidCents),
    today: today,
  );

  group('status', () {
    test('até o dia do fechamento a fatura ainda recebe compras', () {
      final result = statement(
        chargedCents: 120000,
        today: DateTime(2027, 1, 5),
      );

      expect(result.status, StatementStatus.open);
    });

    test(
      'depois do fechamento e antes do vencimento ela espera o pagamento',
      () {
        final result = statement(
          chargedCents: 120000,
          today: DateTime(2027, 1, 6),
        );

        expect(result.status, StatementStatus.closed);
      },
    );

    test('no dia do vencimento ainda não está atrasada', () {
      final result = statement(
        chargedCents: 120000,
        today: DateTime(2027, 1, 15),
      );

      expect(result.status, StatementStatus.closed);
    });

    test('depois do vencimento com valor a pagar está atrasada', () {
      final result = statement(
        chargedCents: 120000,
        paidCents: 20000,
        today: DateTime(2027, 1, 16),
      );

      expect(result.status, StatementStatus.overdue);
    });

    test('paga por inteiro, está paga mesmo depois do vencimento', () {
      final result = statement(
        chargedCents: 120000,
        paidCents: 120000,
        today: DateTime(2027, 2, 20),
      );

      expect(result.status, StatementStatus.paid);
    });

    test('sem compras não é considerada paga', () {
      final result = CardStatement.empty(cycle, today: DateTime(2027, 1, 20));

      expect(result.status, StatementStatus.closed);
    });
  });

  group('valor a pagar', () {
    test('é o gasto menos o que já foi pago', () {
      final result = statement(
        chargedCents: 120000,
        paidCents: 50000,
        today: DateTime(2027, 1, 10),
      );

      expect(result.remaining, Money.fromCents(70000));
    });

    test('pagamento a mais não vira valor negativo', () {
      final result = statement(
        chargedCents: 10000,
        paidCents: 15000,
        today: DateTime(2027, 1, 10),
      );

      expect(result.remaining, Money.zero);
    });
  });

  group('rascunho do pagamento', () {
    StatementPaymentDraft draft({
      String? accountId = 'conta-nubank',
      Money? amount,
      DateTime? date,
    }) => StatementPaymentDraft(
      cardId: 'cartao-platinum',
      statementMonth: Month(2027, 1),
      accountId: accountId,
      amount: amount ?? Money.fromCents(120000),
      date: date ?? DateTime(2027, 1, 15),
    );

    test('com conta, valor e data está pronto para salvar', () {
      expect(draft().isValid, isTrue);
    });

    test('sem conta, pede para escolher a conta', () {
      final problems = draft(accountId: null).problems();

      expect(problems[StatementPaymentField.account], contains('conta'));
    });

    test('valor zero não vale', () {
      final problems = draft(amount: Money.zero).problems();

      expect(problems.keys, [StatementPaymentField.amount]);
    });
  });
}
