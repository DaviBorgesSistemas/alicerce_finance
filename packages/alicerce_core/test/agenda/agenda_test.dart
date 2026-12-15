import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

import '../lancamentos/fixtures.dart';

void main() {
  // Fecha dia 5, vence dia 15.
  final card = CreditCard(
    id: platinum.cardId,
    name: 'Nubank Platinum',
    lastFourDigits: '7772',
    limit: const Money.fromCents(1000000),
    billingDays: BillingDays(closingDay: 5, dueDay: 15),
    colorHex: '#820ad1',
  );
  final today = DateTime(2026, 12, 10);

  StatementTotals totals(Month month, int charged, {int paid = 0}) =>
      StatementTotals(
        cardId: card.id,
        month: month,
        charged: Money.fromCents(charged),
        paid: Money.fromCents(paid),
      );

  ExpectedTransaction expected(
    DateTime date,
    int cents, {
    PaymentMeans means = nubank,
  }) => ExpectedTransaction(
    date: date,
    amount: Money.fromCents(cents),
    basedOn: transaction('base-$cents', cents: cents, means: means),
  );

  Agenda agenda({
    List<StatementTotals> statementTotals = const [],
    List<ExpectedTransaction> expectedTransactions = const [],
    List<Debt> debts = const [],
    List<InsurancePolicy> policies = const [],
  }) => Agenda(
    cards: [card],
    statementTotals: statementTotals,
    expected: expectedTransactions,
    debts: debts,
    policies: policies,
    today: today,
  );

  Debt debt({
    int installmentCents = 89000,
    int? dueDay = 12,
    String name = 'Financiamento do carro',
  }) => Debt(
    id: name,
    type: DebtType.financing,
    name: name,
    institution: 'Banco',
    balance: const Money.fromCents(3500000),
    installment: Money.fromCents(installmentCents),
    dueDay: dueDay,
  );

  InsurancePolicy policy({DateTime? renewalDate}) => InsurancePolicy(
    id: 'apolice-vida',
    insurer: 'Porto',
    type: InsuranceType.life,
    coverage: const Money.fromCents(50000000),
    premium: const Money.fromCents(18900),
    renewalDate: renewalDate,
  );

  group('renovações de apólices', () {
    test('a renovação aparece no dia, como aviso sem valor', () {
      final events = agenda(
        policies: [policy(renewalDate: DateTime(2026, 12, 20))],
      ).eventsBetween(DateTime(2026, 12, 1), DateTime(2026, 12, 31));

      final renewal = events.whereType<PolicyRenewalEvent>().single;
      expect(renewal.date, DateTime(2026, 12, 20));
      expect(renewal.amount, isNull);
      expect(renewal.isDeadline, isTrue);
      expect(renewal.movesAccounts, isFalse);
    });

    test('apólice sem data de renovação não aparece', () {
      final events = agenda(
        policies: [policy()],
      ).eventsBetween(DateTime(2026, 12, 1), DateTime(2027, 12, 31));

      expect(events.whereType<PolicyRenewalEvent>(), isEmpty);
    });

    test('renovação que já passou fica de fora', () {
      final events = agenda(
        policies: [policy(renewalDate: DateTime(2026, 12, 9))],
      ).eventsBetween(DateTime(2026, 12, 1), DateTime(2026, 12, 31));

      expect(events.whereType<PolicyRenewalEvent>(), isEmpty);
    });

    test('renovação no mês seguinte não entra no mês atual', () {
      final events = agenda(
        policies: [policy(renewalDate: DateTime(2027, 1, 5))],
      ).eventsBetween(DateTime(2026, 12, 1), DateTime(2026, 12, 31));

      expect(events.whereType<PolicyRenewalEvent>(), isEmpty);
    });

    test('a renovação não conta no que falta pagar do mês', () {
      final remaining = agenda(
        policies: [policy(renewalDate: DateTime(2026, 12, 20))],
      ).remainingIn(Month(2026, 12));

      expect(remaining.whereType<PolicyRenewalEvent>(), hasLength(1));
      expect(
        CashOutlook.of(remaining, accountsBalance: Money.zero).paymentCount,
        0,
      );
    });
  });

  group('parcelas de dívidas', () {
    test('a parcela aparece no dia de vencimento, como saída', () {
      final events = agenda(
        debts: [debt()],
      ).eventsBetween(DateTime(2026, 12, 1), DateTime(2026, 12, 31));

      final installment = events.whereType<DebtInstallmentEvent>().single;
      expect(installment.date, DateTime(2026, 12, 12));
      expect(installment.amount, const Money.fromCents(-89000));
      expect(installment.movesAccounts, isTrue);
      expect(installment.isDeadline, isTrue);
    });

    test('a parcela repete em cada mês do período', () {
      final events = agenda(
        debts: [debt()],
      ).eventsBetween(DateTime(2026, 12, 1), DateTime(2027, 2, 28));

      expect(
        events.whereType<DebtInstallmentEvent>().map((event) => event.date),
        [DateTime(2026, 12, 12), DateTime(2027, 1, 12), DateTime(2027, 2, 12)],
      );
    });

    test('dia 31 cai no último dia de um mês mais curto', () {
      final events = agenda(
        debts: [debt(dueDay: 31)],
      ).eventsBetween(DateTime(2027, 2, 1), DateTime(2027, 2, 28));

      expect(
        events.whereType<DebtInstallmentEvent>().single.date,
        DateTime(2027, 2, 28),
      );
    });

    test('parcela de antes de hoje não aparece', () {
      final events = agenda(
        debts: [debt(dueDay: 5)],
      ).eventsBetween(DateTime(2026, 12, 1), DateTime(2026, 12, 31));

      expect(events.whereType<DebtInstallmentEvent>(), isEmpty);
    });

    test('dívida sem dia de vencimento ou sem parcela fica de fora', () {
      final events = agenda(
        debts: [
          debt(dueDay: null, name: 'Sem dia'),
          debt(installmentCents: 0, name: 'Sem parcela'),
        ],
      ).eventsBetween(DateTime(2026, 12, 1), DateTime(2026, 12, 31));

      expect(events.whereType<DebtInstallmentEvent>(), isEmpty);
    });

    test('um previsto com o valor da parcela não aparece em dobro', () {
      final events = agenda(
        debts: [debt()],
        expectedTransactions: [
          expected(DateTime(2026, 12, 12), -89000),
          expected(DateTime(2026, 12, 20), -12000),
        ],
      ).eventsBetween(DateTime(2026, 12, 1), DateTime(2026, 12, 31));

      expect(
        events.whereType<ExpectedTransactionEvent>().map(
          (event) => event.amount.cents,
        ),
        [-12000],
      );
    });

    test('a parcela entra no "ainda a pagar" do mês', () {
      final remaining = agenda(debts: [debt()]).remainingIn(Month(2026, 12));

      final outlook = CashOutlook.of(
        remaining,
        accountsBalance: const Money.fromCents(500000),
      );
      expect(outlook.toPay, const Money.fromCents(89000));
      expect(outlook.projectedBalance, const Money.fromCents(411000));
    });
  });

  group('faturas', () {
    test('a fatura com valor a pagar aparece no dia do vencimento', () {
      final events = agenda(
        statementTotals: [totals(Month(2026, 12), 80000, paid: 30000)],
      ).eventsBetween(DateTime(2026, 12, 1), DateTime(2026, 12, 31));

      final due = events.whereType<StatementDueEvent>().single;
      expect(due.date, DateTime(2026, 12, 15));
      expect(due.amount, const Money.fromCents(-50000));
    });

    test('fatura paga não tem vencimento na agenda', () {
      final events = agenda(
        statementTotals: [totals(Month(2026, 12), 80000, paid: 80000)],
      ).eventsBetween(DateTime(2026, 12, 1), DateTime(2026, 12, 31));

      expect(events.whereType<StatementDueEvent>(), isEmpty);
    });

    test('o fechamento aparece mesmo sem compras', () {
      final events = agenda().eventsBetween(
        DateTime(2026, 12, 1),
        DateTime(2026, 12, 31),
      );

      final closing = events.whereType<StatementClosingEvent>().single;
      expect(closing.date, DateTime(2026, 12, 5));
      expect(closing.amount, isNull);
    });

    test('fatura que fecha num mês e vence no outro aparece nos dois', () {
      // Fecha dia 25, vence dia 5: a fatura de janeiro fecha em 25/12.
      final lateCard = CreditCard(
        id: 'cartao-tarde',
        name: 'Inter Black',
        lastFourDigits: '1234',
        limit: const Money.fromCents(500000),
        billingDays: BillingDays(closingDay: 25, dueDay: 5),
        colorHex: '#ff7a00',
      );
      final events = Agenda(
        cards: [lateCard],
        statementTotals: [
          StatementTotals(
            cardId: lateCard.id,
            month: Month(2027, 1),
            charged: const Money.fromCents(40000),
            paid: Money.zero,
          ),
        ],
        expected: const [],
        today: today,
      ).eventsBetween(DateTime(2026, 12, 20), DateTime(2027, 1, 10));

      expect(events.map((event) => (event.runtimeType, event.date)), [
        (StatementClosingEvent, DateTime(2026, 12, 25)),
        (StatementDueEvent, DateTime(2027, 1, 5)),
      ]);
    });

    test('a fatura vencida e não paga aparece como atrasada', () {
      final overdue = agenda(
        statementTotals: [
          totals(Month(2026, 11), 60000),
          totals(Month(2026, 12), 80000),
        ],
      ).overdueStatements();

      expect(overdue.single.date, DateTime(2026, 11, 15));
      expect(overdue.single.isOverdue, isTrue);
    });
  });

  group('previstos', () {
    test('previsto com data antes de hoje fica fora da agenda', () {
      final events = agenda(
        expectedTransactions: [
          expected(DateTime(2026, 12, 8), -9990),
          expected(DateTime(2026, 12, 10), -15000),
        ],
      ).eventsBetween(DateTime(2026, 12, 1), DateTime(2026, 12, 31));

      final dates = events.whereType<ExpectedTransactionEvent>().map(
        (event) => event.date,
      );
      expect(dates, [DateTime(2026, 12, 10)]);
    });

    test('no mesmo dia, as maiores saídas vêm primeiro', () {
      final events = agenda(
        expectedTransactions: [
          expected(DateTime(2026, 12, 20), -9990),
          expected(DateTime(2026, 12, 20), 850000),
          expected(DateTime(2026, 12, 20), -150000),
        ],
      ).eventsBetween(DateTime(2026, 12, 20), DateTime(2026, 12, 20));

      expect(events.map((event) => event.amount!.cents), [
        -150000,
        -9990,
        850000,
      ]);
    });
  });

  test('os próximos dias começam pelas faturas atrasadas', () {
    final upcoming = agenda(
      statementTotals: [
        totals(Month(2026, 11), 60000),
        totals(Month(2026, 12), 80000),
      ],
      expectedTransactions: [expected(DateTime(2026, 12, 12), -9990)],
    ).upcoming(days: 30);

    expect(upcoming.map((event) => (event.runtimeType, event.date)), [
      (StatementDueEvent, DateTime(2026, 11, 15)),
      (ExpectedTransactionEvent, DateTime(2026, 12, 12)),
      (StatementDueEvent, DateTime(2026, 12, 15)),
      (StatementClosingEvent, DateTime(2027, 1, 5)),
    ]);
  });

  group('recortes por mês', () {
    final withEverything = agenda(
      statementTotals: [
        totals(Month(2026, 11), 60000), // atrasada
        totals(Month(2026, 12), 80000), // vence 15/12
        totals(Month(2027, 1), 20000), // vence 15/01
      ],
      expectedTransactions: [
        expected(DateTime(2026, 12, 20), -150000),
        expected(DateTime(2027, 1, 20), -150000),
      ],
    );

    Iterable<(Type, DateTime)> describe(List<AgendaEvent> events) => events
        .where((event) => event.amount != null)
        .map((event) => (event.runtimeType, event.date));

    test('no mês atual, falta o que vem de hoje em diante e o atrasado', () {
      expect(describe(withEverything.remainingIn(Month(2026, 12))), [
        (StatementDueEvent, DateTime(2026, 11, 15)),
        (StatementDueEvent, DateTime(2026, 12, 15)),
        (ExpectedTransactionEvent, DateTime(2026, 12, 20)),
      ]);
    });

    test('num mês futuro, falta o mês inteiro, sem o atrasado', () {
      expect(describe(withEverything.remainingIn(Month(2027, 1))), [
        (StatementDueEvent, DateTime(2027, 1, 15)),
        (ExpectedTransactionEvent, DateTime(2027, 1, 20)),
      ]);
    });

    test('até o fim de um mês futuro conta também o resto deste mês', () {
      expect(describe(withEverything.untilEndOf(Month(2027, 1))), hasLength(5));
    });

    test('mês passado não tem nada pela frente', () {
      expect(withEverything.remainingIn(Month(2026, 11)), isEmpty);
      expect(withEverything.untilEndOf(Month(2026, 11)), isEmpty);
    });
  });

  group('resumo de caixa', () {
    test('soma o que sai e entra nas contas e projeta o saldo', () {
      final events = agenda(
        statementTotals: [totals(Month(2026, 12), 80000)],
        expectedTransactions: [
          expected(DateTime(2026, 12, 20), -150000),
          expected(DateTime(2026, 12, 22), 850000),
        ],
      ).eventsBetween(today, DateTime(2026, 12, 31));

      final outlook = CashOutlook.of(
        events,
        accountsBalance: const Money.fromCents(300000),
      );

      expect(outlook.toPay, const Money.fromCents(230000));
      expect(outlook.toReceive, const Money.fromCents(850000));
      expect(outlook.paymentCount, 2);
      expect(outlook.projectedBalance, const Money.fromCents(920000));
    });

    test('compra prevista no cartão não sai das contas', () {
      final events = agenda(
        expectedTransactions: [
          expected(DateTime(2026, 12, 20), -5590, means: platinum),
        ],
      ).eventsBetween(today, DateTime(2026, 12, 31));

      final outlook = CashOutlook.of(events, accountsBalance: Money.zero);

      expect(outlook.toPay, Money.zero);
      expect(outlook.paymentCount, 0);
    });
  });
}
