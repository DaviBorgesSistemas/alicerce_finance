import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

import '../lancamentos/fixtures.dart';

void main() {
  // Fecha dia 5, vence dia 15: a fatura de dezembro fechou em 5/12.
  final card = CreditCard(
    id: platinum.cardId,
    name: 'Nubank Platinum',
    lastFourDigits: '7772',
    limit: const Money.fromCents(1000000),
    billingDays: BillingDays(closingDay: 5, dueDay: 15),
    colorHex: '#820ad1',
  );
  final today = DateTime(2026, 12, 12);

  StatementTotals decemberStatement({int charged = 120000, int paid = 0}) =>
      StatementTotals(
        cardId: card.id,
        month: Month(2026, 12),
        charged: Money.fromCents(charged),
        paid: Money.fromCents(paid),
      );

  Agenda agenda({
    List<StatementTotals> totals = const [],
    List<Debt> debts = const [],
    List<InsurancePolicy> policies = const [],
    DateTime? now,
  }) => Agenda(
    cards: [card],
    statementTotals: totals,
    expected: const [],
    debts: debts,
    policies: policies,
    today: now ?? today,
  );

  Account account({DateTime? balanceUpdatedAt}) => Account(
    id: 'conta-nubank',
    institution: 'Nubank',
    type: AccountType.checking,
    colorHex: '#820ad1',
    initials: 'NU',
    balance: const Money.fromCents(100000),
    balanceUpdatedAt: balanceUpdatedAt,
  );

  CategoryGoal goal(
    Category category, {
    required int goalCents,
    int spent = 0,
  }) => CategoryGoal(
    category: category,
    average: Money.fromCents(goalCents),
    goal: Money.fromCents(goalCents),
    spent: Money.fromCents(spent),
  );

  List<AppAlert> build({
    int uncategorized = 0,
    List<CategoryGoal> goals = const [],
    Agenda? agendaOfDay,
    List<CardUsage> usages = const [],
    List<Account> accounts = const [],
    DateTime? on,
  }) => buildAppAlerts(
    today: on ?? today,
    uncategorizedThisMonth: uncategorized,
    monthGoals: goals,
    agenda: agendaOfDay ?? agenda(),
    cardUsages: usages,
    accounts: accounts,
  );

  test('sem nada a avisar, a lista é vazia', () {
    final alerts = build(
      accounts: [account(balanceUpdatedAt: DateTime(2026, 12, 1))],
    );

    expect(alerts, isEmpty);
  });

  group('lançamentos sem categoria', () {
    test('avisam com a quantidade do mês', () {
      final alert = build(
        uncategorized: 12,
      ).whereType<UncategorizedTransactionsAlert>().single;

      expect(alert.count, 12);
      expect(alert.severity, AlertSeverity.warning);
      expect(alert.notifiesSystem, isTrue);
    });

    test('o aviso do Windows se repete uma vez por dia', () {
      UncategorizedTransactionsAlert on(DateTime day) =>
          UncategorizedTransactionsAlert(count: 3, today: day);

      expect(
        on(DateTime(2026, 12, 12)).key,
        isNot(on(DateTime(2026, 12, 13)).key),
      );
    });
  });

  group('metas', () {
    test('categoria de gasto acima da meta vira alerta crítico', () {
      final alert = build(
        goals: [goal(mercado, goalCents: 100000, spent: 112000)],
      ).whereType<GoalExceededAlert>().single;

      expect(alert.categoryName, 'Mercado');
      expect(alert.excess, const Money.fromCents(12000));
      expect(alert.severity, AlertSeverity.critical);
      expect(alert.key, 'goal:2026-12:c-mercado');
    });

    test('meta exatamente atingida não é meta estourada', () {
      final alerts = build(
        goals: [goal(mercado, goalCents: 100000, spent: 100000)],
      );

      expect(alerts, isEmpty);
    });

    test('categoria sem meta não gera alerta', () {
      final alerts = build(goals: [goal(mercado, goalCents: 0, spent: 50000)]);

      expect(alerts, isEmpty);
    });

    test('investimento acima da meta não é alerta de gasto', () {
      const investimentos = CategoryGroup(
        id: 'g-invest',
        name: 'Investimentos',
        kind: CategoryGroupKind.investment,
        colorHex: '#3772bd',
      );
      const acoes = Category(
        id: 'c-acoes',
        name: 'Ações',
        group: investimentos,
      );

      final alerts = build(
        goals: [goal(acoes, goalCents: 100000, spent: 150000)],
      );

      expect(alerts, isEmpty);
    });
  });

  group('faturas', () {
    test('fatura fechada vencendo em 3 dias avisa o Windows', () {
      // Vence dia 15; hoje é dia 12.
      final alert = build(
        agendaOfDay: agenda(totals: [decemberStatement()]),
      ).whereType<StatementDueAlert>().single;

      expect(alert.cardName, 'Nubank Platinum •••• 7772');
      expect(alert.daysUntilDue, 3);
      expect(alert.remaining, const Money.fromCents(120000));
      expect(alert.severity, AlertSeverity.warning);
      expect(alert.notifiesSystem, isTrue);
      expect(alert.key, 'statement-due:cartao-platinum:2026-12');
    });

    test('fatura que vence daqui a 6 dias fica só no sino', () {
      final sixDaysBefore = DateTime(2026, 12, 9);
      final alert = build(
        on: sixDaysBefore,
        agendaOfDay: agenda(totals: [decemberStatement()], now: sixDaysBefore),
      ).whereType<StatementDueAlert>().single;

      expect(alert.daysUntilDue, 6);
      expect(alert.notifiesSystem, isFalse);
    });

    test('fatura atrasada é crítica e avisa de novo a cada dia', () {
      StatementDueAlert overdueOn(DateTime day) => build(
        on: day,
        agendaOfDay: agenda(totals: [decemberStatement()], now: day),
      ).whereType<StatementDueAlert>().single;

      final onTheSeventeenth = overdueOn(DateTime(2026, 12, 17));
      final onTheEighteenth = overdueOn(DateTime(2026, 12, 18));

      expect(onTheSeventeenth.isOverdue, isTrue);
      expect(onTheSeventeenth.severity, AlertSeverity.critical);
      expect(onTheSeventeenth.key, isNot(onTheEighteenth.key));
    });

    test('fatura já paga não gera alerta', () {
      final alerts = build(
        agendaOfDay: agenda(
          totals: [decemberStatement(charged: 120000, paid: 120000)],
        ),
      );

      expect(alerts.whereType<StatementDueAlert>(), isEmpty);
    });

    test('fatura ainda aberta não avisa, porque o valor ainda muda', () {
      // Dia 3: a fatura de dezembro ainda recebe compras (fecha dia 5).
      final beforeClosing = DateTime(2026, 12, 3);
      final alerts = build(
        on: beforeClosing,
        agendaOfDay: agenda(totals: [decemberStatement()], now: beforeClosing),
      );

      expect(alerts.whereType<StatementDueAlert>(), isEmpty);
    });
  });

  group('parcelas e renovações', () {
    Debt debt({int dueDay = 14}) => Debt(
      id: 'financiamento-carro',
      type: DebtType.financing,
      name: 'Financiamento do carro',
      institution: 'Banco',
      balance: const Money.fromCents(3500000),
      installment: const Money.fromCents(89000),
      dueDay: dueDay,
    );

    InsurancePolicy policy(DateTime renewalDate) => InsurancePolicy(
      id: 'apolice-vida',
      insurer: 'Porto',
      type: InsuranceType.life,
      coverage: const Money.fromCents(50000000),
      premium: const Money.fromCents(18900),
      renewalDate: renewalDate,
    );

    test('parcela vencendo em 2 dias avisa o Windows', () {
      final alert = build(
        agendaOfDay: agenda(debts: [debt()]),
      ).whereType<InstallmentDueAlert>().single;

      expect(alert.debtName, 'Financiamento do carro');
      expect(alert.daysUntilDue, 2);
      expect(alert.amount, const Money.fromCents(89000));
      expect(alert.notifiesSystem, isTrue);
    });

    test('parcela só no fim da semana fica só no sino', () {
      final alert = build(
        agendaOfDay: agenda(debts: [debt(dueDay: 18)]),
      ).whereType<InstallmentDueAlert>().single;

      expect(alert.daysUntilDue, 6);
      expect(alert.notifiesSystem, isFalse);
    });

    test('renovação de apólice nos próximos 7 dias avisa', () {
      final alert = build(
        agendaOfDay: agenda(policies: [policy(DateTime(2026, 12, 17))]),
      ).whereType<PolicyRenewalAlert>().single;

      expect(alert.policyName, 'Seguro Vida · Porto');
      expect(alert.daysUntilRenewal, 5);
      expect(alert.notifiesSystem, isTrue);
    });

    test('renovação além de 7 dias não aparece', () {
      final alerts = build(
        agendaOfDay: agenda(policies: [policy(DateTime(2026, 12, 25))]),
      );

      expect(alerts.whereType<PolicyRenewalAlert>(), isEmpty);
    });
  });

  group('limite do cartão', () {
    CardUsage usage(int usedCents) => CardUsage(
      card: card,
      totals: [decemberStatement(charged: usedCents)],
      today: today,
    );

    test('mais de 80% do limite em uso é alerta crítico', () {
      final alert = build(
        usages: [usage(850000)],
      ).whereType<CardLimitAlert>().single;

      expect(alert.usedPercent, 85);
      expect(alert.severity, AlertSeverity.critical);
    });

    test('exatamente 80% ainda não é alerta', () {
      final alerts = build(usages: [usage(800000)]);

      expect(alerts.whereType<CardLimitAlert>(), isEmpty);
    });
  });

  group('saldos desatualizados', () {
    test('contas sem atualização há mais de 30 dias ficam só no sino', () {
      final alert = build(
        accounts: [
          account(balanceUpdatedAt: DateTime(2026, 10, 1)),
          account(),
          account(balanceUpdatedAt: DateTime(2026, 12, 10)),
        ],
      ).whereType<StaleBalancesAlert>().single;

      expect(alert.count, 2);
      expect(alert.severity, AlertSeverity.info);
      expect(alert.notifiesSystem, isFalse);
    });
  });

  test('os mais urgentes vêm primeiro', () {
    final alerts = build(
      uncategorized: 2,
      goals: [goal(mercado, goalCents: 100000, spent: 112000)],
      accounts: [account()],
    );

    expect(alerts.map((alert) => alert.severity), [
      AlertSeverity.critical,
      AlertSeverity.warning,
      AlertSeverity.info,
    ]);
  });
}
