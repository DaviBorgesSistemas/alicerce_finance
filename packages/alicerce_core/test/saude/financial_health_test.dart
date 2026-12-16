import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

import '../lancamentos/fixtures.dart';
import '../plano/plano_fixtures.dart';

void main() {
  const dividas = CategoryGroup(
    id: 'g-dividas',
    code: 'dividas',
    name: 'Dívidas',
    kind: CategoryGroupKind.expense,
    colorHex: '#c2577a',
  );
  const emprestimo = Category(
    id: 'c-dividas',
    name: 'Dívidas e empréstimos',
    group: dividas,
  );
  final categories = [salario, mercado, emprestimo, tesouro, fatura];

  NetWorth netWorthOf({
    int investmentsCents = 0,
    int accountsCents = 0,
    int possessionsCents = 0,
    int debtsCents = 0,
  }) => NetWorth(
    investments: Money.fromCents(investmentsCents),
    accountsBalance: Money.fromCents(accountsCents),
    possessions: [
      if (possessionsCents > 0)
        Possession(
          id: 'apto',
          type: PossessionType.realEstate,
          name: 'Apartamento',
          value: Money.fromCents(possessionsCents),
        ),
    ],
    debts: [
      if (debtsCents > 0)
        Debt(
          id: 'carro',
          type: DebtType.financing,
          name: 'Financiamento do carro',
          institution: 'Banco',
          balance: Money.fromCents(debtsCents),
          installment: Money.zero,
        ),
    ],
  );

  GoalProgress reserveOf({required int allocatedCents, int targetCents = 0}) =>
      GoalProgress(
        current: Money.fromCents(allocatedCents),
        target: Money.fromCents(targetCents),
      );

  /// Resumo dos projetos de curto prazo; sem valores, é o prazo sem projetos.
  ProjectHorizonSummary shortTermOf({
    int targetCents = 0,
    int allocatedCents = 0,
  }) => ProjectHorizonSummary(
    horizon: ProjectHorizon.shortTerm,
    projectCount: targetCents > 0 ? 1 : 0,
    target: Money.fromCents(targetCents),
    allocated: Money.fromCents(allocatedCents),
    monthlySaving: Money.zero,
  );

  /// Simulação com os valores já resolvidos, sem rodar a conta de juros.
  RetirementProjection retirementOf({
    required int requiredCapitalCents,
    required int projectedCents,
    int requiredMonthlyCents = 0,
    int retireAge = 65,
  }) => RetirementProjection(
    plan: RetirementPlan(retireAge: retireAge),
    currentAge: 35,
    requiredCapital: Money.fromCents(requiredCapitalCents),
    requiredMonthlyContribution: Money.fromCents(requiredMonthlyCents),
    points: const [],
    projectedAtRetirement: Money.fromCents(projectedCents),
  );

  FinancialHealth assess(
    Map<String, BudgetValues> plan, {
    int uncategorizedThisMonth = 0,
    NetWorth? netWorth,
    GoalProgress? emergencyReserve,
    ProjectHorizonSummary? shortTermProjects,
    RetirementProjection? retirement,
    ProjectsVersusSavings? projectsVersusSavings,
  }) => FinancialHealth.assess(
    plan: PlanSummary.of(categories, plan),
    uncategorizedThisMonth: uncategorizedThisMonth,
    netWorth: netWorth ?? netWorthOf(),
    emergencyReserve: emergencyReserve ?? reserveOf(allocatedCents: 0),
    shortTermProjects: shortTermProjects ?? shortTermOf(),
    retirement: retirement,
    projectsVersusSavings: projectsVersusSavings,
  );

  ScoredPillar monthControlOf(FinancialHealth health) =>
      health.pillars.first as ScoredPillar;

  group('controle do mês', () {
    test('gastando até 80% da renda e sem dívidas, a nota é 100', () {
      final health = assess({
        salario.id: values(1000000, 1000000),
        mercado.id: values(700000, 700000),
      });

      final pillar = monthControlOf(health);
      expect(pillar.score, 100);
      expect(pillar.hasAlert, isFalse);
      expect(
        (pillar.messages.single as SpendingWithinIncome).spendingRatio,
        closeTo(0.7, 0.0001),
      );
    });

    test('gastando 110% da renda, perde metade da parte do gasto', () {
      final health = assess({
        salario.id: values(1000000, 1000000),
        mercado.id: values(1100000, 1000000),
      });

      final pillar = monthControlOf(health);
      expect(pillar.score, 65);
      expect(
        (pillar.messages.first as SpendingAboveIncome).excessRatio,
        closeTo(0.1, 0.0001),
      );
      expect(pillar.hasAlert, isTrue);
    });

    test('dívidas acima de 10% dos gastos tiram nota e avisam', () {
      final health = assess({
        salario.id: values(1000000, 1000000),
        mercado.id: values(600000, 600000),
        emprestimo.id: values(200000, 200000),
      });

      final pillar = monthControlOf(health);
      expect(pillar.score, 82);
      expect(
        pillar.messages.whereType<HighDebtShare>().single.share,
        closeTo(0.25, 0.0001),
      );
    });

    test('investimento conta como gasto, como nos KPIs do plano', () {
      final health = assess({
        salario.id: values(1000000, 1000000),
        mercado.id: values(800000, 800000),
        tesouro.id: values(300000, 300000),
      });

      expect(monthControlOf(health).score, 65);
    });

    test('gasto a partir de 140% e dívidas a partir de 35% zeram a nota', () {
      final health = assess({
        salario.id: values(500000, 500000),
        mercado.id: values(400000, 400000),
        emprestimo.id: values(300000, 300000),
      });

      expect(monthControlOf(health).score, 0);
    });

    test('lançamentos sem categoria no mês viram um aviso', () {
      final health = assess({
        salario.id: values(1000000, 1000000),
        mercado.id: values(700000, 700000),
      }, uncategorizedThisMonth: 12);

      final pillar = monthControlOf(health);
      expect(
        pillar.messages.whereType<UncategorizedTransactions>().single.count,
        12,
      );
      expect(pillar.score, 100);
      expect(pillar.hasAlert, isTrue);
    });

    test('sem renda no plano, não dá nota, mas mantém o aviso', () {
      final health = assess({
        mercado.id: values(700000, 700000),
      }, uncategorizedThisMonth: 3);

      final pillar = health.pillars.first as PillarNeedsPlanIncome;
      expect(
        pillar.messages.single,
        isA<UncategorizedTransactions>().having(
          (message) => message.count,
          'count',
          3,
        ),
      );
      expect(health.overallScore, isNull);
    });
  });

  group('solidez patrimonial', () {
    ScoredPillar wealthOf(FinancialHealth health) =>
        health.pillars[1] as ScoredPillar;

    test('sem nenhum ativo cadastrado, o pilar pede o cadastro', () {
      final health = assess({});

      expect(health.pillars[1], isA<PillarNeedsAssets>());
    });

    test('sem dívidas e tudo investido, a nota é 100', () {
      final health = assess(
        {},
        netWorth: netWorthOf(investmentsCents: 5000000),
      );

      final pillar = wealthOf(health);
      expect(pillar.score, 100);
      expect(pillar.messages.first, isA<NoDebts>());
      expect(pillar.hasAlert, isFalse);
    });

    test('dívida de 25% dos ativos e metade investida dá 50', () {
      // Ativos de R$ 40.000 (R$ 20.000 investidos e R$ 20.000 num imóvel);
      // dívida de R$ 10.000: metade da parte da dívida e metade da investida.
      final health = assess(
        {},
        netWorth: netWorthOf(
          investmentsCents: 2000000,
          possessionsCents: 2000000,
          debtsCents: 1000000,
        ),
      );

      final pillar = wealthOf(health);
      expect(pillar.score, 50);
      final debts = pillar.messages.first as DebtsOverAssets;
      expect(debts.debtsTotal, const Money.fromCents(1000000));
      expect(debts.shareOfAssets, closeTo(0.25, 0.0001));
      expect(pillar.hasAlert, isTrue);
    });

    test('dívida de metade dos ativos ou mais zera a parte do '
        'endividamento', () {
      final health = assess(
        {},
        netWorth: netWorthOf(possessionsCents: 1000000, debtsCents: 900000),
      );

      expect(wealthOf(health).score, 0);
    });

    test('mais de 60% dos ativos investidos é uma boa notícia', () {
      final health = assess(
        {},
        netWorth: netWorthOf(investmentsCents: 700000, accountsCents: 300000),
      );

      final message = wealthOf(health).messages.last as IncomeGeneratingAssets;
      expect(message.share, closeTo(0.7, 0.0001));
      expect(message.level, HealthMessageLevel.good);
    });
  });

  group('nota geral', () {
    test('os pilares sem dados ficam fora da média', () {
      final health = assess({
        salario.id: values(1000000, 1000000),
        mercado.id: values(600000, 600000),
        emprestimo.id: values(200000, 200000),
      });

      // Sem meta de reserva e sem projetos de curto prazo, não há o que
      // cobrar: o pilar das reservas vale 100 e entra na média (82 e 100).
      expect(health.overallScore, 91);
      expect(health.scoredPillarCount, 2);
      expect(
        [for (final pillar in health.pillars) pillar.pillar],
        [
          HealthPillar.monthControl,
          HealthPillar.wealthSolidity,
          HealthPillar.independence,
          HealthPillar.reservesAndGoals,
        ],
      );
      expect(health.pillars[1], isA<PillarNeedsAssets>());
      expect(health.pillars[2], isA<PillarNeedsRetirementSetup>());
      expect(health.pillars[3], isA<ScoredPillar>());
    });

    test('média arredondada de mais de um pilar com nota', () {
      const health = FinancialHealth([
        ScoredPillar(HealthPillar.monthControl, score: 82, messages: []),
        ScoredPillar(HealthPillar.wealthSolidity, score: 45, messages: []),
        PillarNeedsRetirementSetup(
          HealthPillar.independence,
          missing: RetirementSetupStep.birthDate,
        ),
      ]);

      expect(health.overallScore, 64);
    });

    test('com os quatro pilares avaliados, a nota é a média dos quatro', () {
      final health = assess(
        {
          salario.id: values(1000000, 1000000),
          mercado.id: values(700000, 700000),
        },
        netWorth: netWorthOf(investmentsCents: 5000000),
        retirement: retirementOf(
          requiredCapitalCents: 100000000,
          projectedCents: 50000000,
        ),
      );

      // Controle do mês 100, solidez 100, independência 50, reservas 100.
      expect(health.scoredPillarCount, 4);
      expect(health.overallScore, 88);
    });
  });

  group('rumo à independência', () {
    ScoredPillar independenceOf(FinancialHealth health) =>
        health.pillars[2] as ScoredPillar;

    test('patrimônio projetado igual ao necessário dá 100 e é boa notícia', () {
      final health = assess(
        {},
        retirement: retirementOf(
          requiredCapitalCents: 100000000,
          projectedCents: 100000000,
        ),
      );

      final pillar = independenceOf(health);
      expect(pillar.score, 100);
      expect(pillar.messages.single, isA<RetirementCapitalFunded>());
      expect(pillar.messages.single.level, HealthMessageLevel.good);
      expect(pillar.hasAlert, isFalse);
    });

    test('metade do necessário dá 50 e pede atenção, com o aporte '
        'necessário', () {
      final health = assess(
        {},
        retirement: retirementOf(
          requiredCapitalCents: 100000000,
          projectedCents: 50000000,
          requiredMonthlyCents: 250000,
          retireAge: 60,
        ),
      );

      final pillar = independenceOf(health);
      expect(pillar.score, 50);
      final funded = pillar.messages.first as RetirementCapitalFunded;
      expect(funded.ratio, closeTo(0.5, 0.0001));
      expect(funded.level, HealthMessageLevel.warning);
      final contribution = pillar.messages.last as RetirementContributionNeeded;
      expect(contribution.monthlyContribution, const Money.fromCents(250000));
      expect(contribution.retireAge, 60);
      expect(contribution.level, HealthMessageLevel.warning);
    });

    test('menos de metade do necessário é ruim', () {
      final health = assess(
        {},
        retirement: retirementOf(
          requiredCapitalCents: 100000000,
          projectedCents: 20000000,
          requiredMonthlyCents: 400000,
        ),
      );

      final pillar = independenceOf(health);
      expect(pillar.score, 20);
      expect(pillar.messages.first.level, HealthMessageLevel.bad);
    });

    test('150% do necessário limita a nota a 100, mas a mensagem mostra '
        '150%', () {
      final health = assess(
        {},
        retirement: retirementOf(
          requiredCapitalCents: 100000000,
          projectedCents: 150000000,
        ),
      );

      final pillar = independenceOf(health);
      expect(pillar.score, 100);
      expect(
        (pillar.messages.single as RetirementCapitalFunded).ratio,
        closeTo(1.5, 0.0001),
      );
    });

    test('sem data de nascimento, o pilar pede a data e fica fora da '
        'média', () {
      final health = assess({
        salario.id: values(1000000, 1000000),
        mercado.id: values(700000, 700000),
      });

      final pillar = health.pillars[2] as PillarNeedsRetirementSetup;
      expect(pillar.missing, RetirementSetupStep.birthDate);
      // Só o controle do mês e as reservas (solidez também sem dados).
      expect(health.scoredPillarCount, 2);
    });

    test('sem renda desejada maior que as outras fontes, o pilar pede a '
        'renda', () {
      final health = assess(
        {},
        retirement: retirementOf(requiredCapitalCents: 0, projectedCents: 0),
      );

      final pillar = health.pillars[2] as PillarNeedsRetirementSetup;
      expect(pillar.missing, RetirementSetupStep.desiredIncome);
    });

    test('quem já passou da idade de aposentar é avaliado pelo patrimônio '
        'de hoje', () {
      final projection = simulateRetirement(
        plan: const RetirementPlan(
          desiredIncome: Money.fromCents(500000),
          retireAge: 60,
        ),
        currentAge: 70,
        investedToday: const Money.fromCents(20000000),
      );

      final pillar = assess({}, retirement: projection).pillars[2];

      expect(pillar, isA<ScoredPillar>());
      expect(
        (pillar as ScoredPillar).messages.first,
        isA<RetirementCapitalFunded>().having(
          (message) => message.ratio,
          'ratio',
          closeTo(projection.fundedRatio, 0.0001),
        ),
      );
    });
  });

  group('reservas e objetivos', () {
    final planWithIncome = {
      salario.id: values(1000000, 1000000),
      mercado.id: values(700000, 700000),
    };

    ScoredPillar reservesOf(FinancialHealth health) =>
        health.pillars[3] as ScoredPillar;

    test('reserva pela metade e projetos de curto prazo cheios dão 70', () {
      final health = assess(
        planWithIncome,
        emergencyReserve: reserveOf(
          allocatedCents: 3000000,
          targetCents: 6000000,
        ),
        shortTermProjects: shortTermOf(
          targetCents: 2000000,
          allocatedCents: 2000000,
        ),
      );

      final pillar = reservesOf(health);
      expect(pillar.score, 70);
      expect(
        pillar.messages.whereType<EmergencyReserveFunded>().single.ratio,
        closeTo(0.5, 0.0001),
      );
      expect(
        pillar.messages.whereType<ShortTermProjectsFunded>().single.ratio,
        1,
      );
      expect(pillar.hasAlert, isTrue);
    });

    test('reserva cheia e sem projetos de curto prazo dão 100', () {
      final health = assess(
        planWithIncome,
        emergencyReserve: reserveOf(
          allocatedCents: 6000000,
          targetCents: 6000000,
        ),
      );

      final pillar = reservesOf(health);
      expect(pillar.score, 100);
      expect(pillar.messages.single, isA<EmergencyReserveFunded>());
      expect(pillar.hasAlert, isFalse);
    });

    test('reserva vazia e projetos de curto prazo pela metade dão 20', () {
      final health = assess(
        planWithIncome,
        emergencyReserve: reserveOf(allocatedCents: 0, targetCents: 6000000),
        shortTermProjects: shortTermOf(
          targetCents: 2000000,
          allocatedCents: 1000000,
        ),
      );

      expect(reservesOf(health).score, 20);
    });

    test('reserva acima da meta e projetos acima do necessário passam de 100 '
        'só na mensagem, não na nota', () {
      final health = assess(
        planWithIncome,
        emergencyReserve: reserveOf(
          allocatedCents: 9000000,
          targetCents: 6000000,
        ),
        shortTermProjects: shortTermOf(
          targetCents: 1000000,
          allocatedCents: 3000000,
        ),
      );

      final pillar = reservesOf(health);
      expect(pillar.score, 100);
      expect(
        pillar.messages.whereType<EmergencyReserveFunded>().single.ratio,
        closeTo(1.5, 0.0001),
      );
      expect(
        pillar.messages.whereType<ShortTermProjectsFunded>().single.ratio,
        1,
      );
    });

    test('sem meta de reserva, só os projetos de curto prazo pesam', () {
      final health = assess(
        planWithIncome,
        shortTermProjects: shortTermOf(
          targetCents: 2000000,
          allocatedCents: 500000,
        ),
      );

      // Reserva vale 1 (60) e projetos 25% de 40 (10).
      final pillar = reservesOf(health);
      expect(pillar.score, 70);
      expect(pillar.messages.single, isA<ShortTermProjectsFunded>());
    });

    test('sem renda no plano, não dá nota, mas mantém a mensagem dos '
        'projetos', () {
      final health = assess(
        {mercado.id: values(700000, 700000)},
        emergencyReserve: reserveOf(
          allocatedCents: 1000000,
          targetCents: 6000000,
        ),
        shortTermProjects: shortTermOf(
          targetCents: 2000000,
          allocatedCents: 1000000,
        ),
      );

      final pillar = health.pillars[3] as PillarNeedsPlanIncome;
      expect(pillar.messages.single, isA<ShortTermProjectsFunded>());
    });

    test('a mensagem de poupança × projetos não muda a nota do pilar', () {
      final plan = {
        salario.id: values(1000000, 1000000),
        mercado.id: values(700000, 700000),
      };
      const covers = ProjectsVersusSavings(
        projectCount: 1,
        neededByProjects: Money.fromCents(100000),
        projectedSavings: Money.fromCents(500000),
      );

      final without = assess(plan).pillars[3] as ScoredPillar;
      final with_ =
          assess(plan, projectsVersusSavings: covers).pillars[3]
              as ScoredPillar;

      expect(with_.score, without.score);
      expect(with_.messages.last, isA<SavingsCoverProjects>());
    });

    test(
      'poupança que não cobre os projetos vira aviso, e sem poupança, alerta',
      () {
        const short = ProjectsVersusSavings(
          projectCount: 1,
          neededByProjects: Money.fromCents(900000),
          projectedSavings: Money.fromCents(500000),
        );
        const none = ProjectsVersusSavings(
          projectCount: 1,
          neededByProjects: Money.fromCents(900000),
          projectedSavings: Money.zero,
        );
        final plan = {
          salario.id: values(1000000, 1000000),
          mercado.id: values(700000, 700000),
        };

        final warning =
            (assess(plan, projectsVersusSavings: short).pillars[3]
                    as ScoredPillar)
                .messages
                .last;
        final bad =
            (assess(plan, projectsVersusSavings: none).pillars[3]
                    as ScoredPillar)
                .messages
                .last;

        expect(warning, isA<SavingsShortOfProjects>());
        expect(warning.level, HealthMessageLevel.warning);
        expect(bad.level, HealthMessageLevel.bad);
      },
    );

    test('sem projetos para comparar, a mensagem não aparece', () {
      const nothing = ProjectsVersusSavings(
        projectCount: 0,
        neededByProjects: Money.zero,
        projectedSavings: Money.fromCents(500000),
      );
      final pillar =
          assess({
                salario.id: values(1000000, 1000000),
                mercado.id: values(700000, 700000),
              }, projectsVersusSavings: nothing).pillars[3]
              as ScoredPillar;

      expect(pillar.messages.whereType<SavingsCoverProjects>(), isEmpty);
    });

    test('nível das mensagens: cheio é bom, metade pede atenção, menos é '
        'ruim', () {
      expect(const EmergencyReserveFunded(1).level, HealthMessageLevel.good);
      expect(
        const EmergencyReserveFunded(0.5).level,
        HealthMessageLevel.warning,
      );
      expect(const ShortTermProjectsFunded(0.49).level, HealthMessageLevel.bad);
    });
  });

  test('faixas da nota', () {
    expect(HealthZone.of(0), HealthZone.critical);
    expect(HealthZone.of(24), HealthZone.critical);
    expect(HealthZone.of(25), HealthZone.atRisk);
    expect(HealthZone.of(44), HealthZone.atRisk);
    expect(HealthZone.of(45), HealthZone.attention);
    expect(HealthZone.of(65), HealthZone.healthy);
    expect(HealthZone.of(84), HealthZone.healthy);
    expect(HealthZone.of(85), HealthZone.excellent);
    expect(HealthZone.of(100), HealthZone.excellent);
  });
}
