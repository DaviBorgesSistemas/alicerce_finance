import '../patrimonio/net_worth.dart';
import '../plano/plan_summary.dart';
import '../shared/money.dart';
import 'health_message.dart';
import 'health_zone.dart';

/// Os quatro pilares da nota de saúde financeira (SAU-03), na ordem da tela.
enum HealthPillar {
  /// Gasto do plano contra a renda e o peso das dívidas (SAU-06).
  monthControl,

  /// Dívidas contra ativos e ativos que geram renda (SAU-07).
  wealthSolidity,

  /// Patrimônio projetado contra o necessário para se aposentar (SAU-08).
  /// Fase 3.
  independence,

  /// Reserva de emergência e projetos de curto prazo já guardados (SAU-09).
  /// Fase 3.
  reservesAndGoals,
}

/// Como está um pilar.
sealed class PillarAssessment {
  const PillarAssessment(this.pillar);

  final HealthPillar pillar;
}

/// Pilar com nota de 0 a 100 e as mensagens que a explicam.
final class ScoredPillar extends PillarAssessment {
  const ScoredPillar(
    super.pillar, {
    required this.score,
    required this.messages,
  });

  final int score;
  final List<HealthMessage> messages;

  HealthZone get zone => HealthZone.of(score);

  /// Alguma mensagem pede atenção (o ponto vermelho na aba).
  bool get hasAlert =>
      messages.any((message) => message.level != HealthMessageLevel.good);
}

/// Pilar que ainda não tem nota porque falta a renda no plano. As
/// [messages] que não dependem dela continuam valendo.
final class PillarNeedsPlanIncome extends PillarAssessment {
  const PillarNeedsPlanIncome(super.pillar, {this.messages = const []});

  final List<HealthMessage> messages;
}

/// Pilar que ainda não tem nota porque a família não cadastrou nenhum
/// ativo (conta com saldo, investimento ou bem).
final class PillarNeedsAssets extends PillarAssessment {
  const PillarNeedsAssets(super.pillar);
}

/// Pilar que depende de telas que o app ainda não tem (aposentadoria,
/// projetos). Fica fora da nota geral.
final class PillarNotYetAvailable extends PillarAssessment {
  const PillarNotYetAvailable(super.pillar);
}

/// A nota de saúde financeira da família (SAU-01): cada pilar e a nota
/// geral, que é a média dos pilares que já têm nota.
///
/// Decidido em 14/12/2026: pilar sem dados não entra na média (o protótipo
/// contava zero), para a nota não cair só porque uma tela ainda não existe.
final class FinancialHealth {
  const FinancialHealth(this.pillars);

  /// Avalia pelo plano de hoje, pelos lançamentos sem categoria do mês e
  /// pelo patrimônio.
  factory FinancialHealth.assess({
    required PlanSummary plan,
    required int uncategorizedThisMonth,
    required NetWorth netWorth,
  }) => FinancialHealth([
    _assessMonthControl(plan, uncategorizedThisMonth),
    _assessWealthSolidity(netWorth),
    const PillarNotYetAvailable(HealthPillar.independence),
    const PillarNotYetAvailable(HealthPillar.reservesAndGoals),
  ]);

  /// Classificações padrão que são dívida (SAU-06).
  static const debtGroupCodes = {'financ', 'dividas'};

  /// Até 80% da renda, o gasto vale nota cheia; a partir de 140%, zero.
  static const _comfortableSpendingRatio = 0.8;
  static const _worstSpendingRatio = 1.4;

  /// Até 10% dos gastos em dívidas, nota cheia; a partir de 35%, zero.
  static const _acceptableDebtShare = 0.1;
  static const _worstDebtShare = 0.35;
  static const _spendingWeight = 0.7;
  static const _debtWeight = 0.3;

  /// Dívidas de 50% dos ativos ou mais zeram a metade da nota que mede o
  /// endividamento (SAU-07).
  static const _worstDebtShareOfAssets = 0.5;
  static const _debtOverAssetsWeight = 0.5;
  static const _investedAssetsWeight = 0.5;

  /// Um por pilar, na ordem de [HealthPillar].
  final List<PillarAssessment> pillars;

  /// Média das notas dos pilares avaliados; `null` se nenhum tem nota.
  int? get overallScore {
    final scores = [
      for (final pillar in pillars)
        if (pillar is ScoredPillar) pillar.score,
    ];
    if (scores.isEmpty) return null;
    final total = scores.fold(0, (sum, score) => sum + score);
    return (total / scores.length).round();
  }

  /// Quantos pilares entram na nota geral.
  int get scoredPillarCount => pillars.whereType<ScoredPillar>().length;

  static PillarAssessment _assessMonthControl(
    PlanSummary plan,
    int uncategorizedThisMonth,
  ) {
    final uncategorized = [
      if (uncategorizedThisMonth > 0)
        UncategorizedTransactions(uncategorizedThisMonth),
    ];
    if (!plan.averageIncome.isPositive) {
      return PillarNeedsPlanIncome(
        HealthPillar.monthControl,
        messages: uncategorized,
      );
    }

    final spendingRatio = _ratio(plan.averageExpense, plan.averageIncome);
    final debtShare = _debtShareOf(plan);
    final spendingScore =
        1 -
        _progress(
          spendingRatio,
          _comfortableSpendingRatio,
          _worstSpendingRatio,
        );
    final debtScore =
        1 - _progress(debtShare, _acceptableDebtShare, _worstDebtShare);
    return ScoredPillar(
      HealthPillar.monthControl,
      score: ((spendingScore * _spendingWeight + debtScore * _debtWeight) * 100)
          .round(),
      messages: [
        if (spendingRatio > 1)
          SpendingAboveIncome(spendingRatio - 1)
        else
          SpendingWithinIncome(spendingRatio),
        if (debtShare > _acceptableDebtShare) HighDebtShare(debtShare),
        ...uncategorized,
      ],
    );
  }

  /// SAU-07: metade da nota pela dívida contra os ativos (cheia sem dívida,
  /// zero com dívida de 50% dos ativos ou mais) e metade pela parte dos
  /// ativos que está investida.
  static PillarAssessment _assessWealthSolidity(NetWorth netWorth) {
    if (netWorth.hasNoAssets) {
      return const PillarNeedsAssets(HealthPillar.wealthSolidity);
    }
    final debtShare = netWorth.debtShareOfAssets;
    final investedShare = netWorth.incomeGeneratingShare.clamp(0.0, 1.0);
    final debtScore = 1 - _progress(debtShare, 0, _worstDebtShareOfAssets);
    return ScoredPillar(
      HealthPillar.wealthSolidity,
      score:
          ((debtScore * _debtOverAssetsWeight +
                      investedShare * _investedAssetsWeight) *
                  100)
              .round(),
      messages: [
        if (netWorth.debtsTotal.isPositive)
          DebtsOverAssets(
            debtsTotal: netWorth.debtsTotal,
            shareOfAssets: debtShare,
          )
        else
          const NoDebts(),
        IncomeGeneratingAssets(investedShare),
      ],
    );
  }

  static double _debtShareOf(PlanSummary plan) {
    if (!plan.averageExpense.isPositive) return 0;
    final debts = Money.sum([
      for (final groupBudget in plan.groups)
        if (debtGroupCodes.contains(groupBudget.group.code))
          groupBudget.values.average,
    ]);
    return _ratio(debts, plan.averageExpense);
  }

  static double _ratio(Money part, Money whole) => part.cents / whole.cents;

  /// 0 até [from], 1 a partir de [to], proporcional no meio.
  static double _progress(double value, double from, double to) =>
      ((value - from) / (to - from)).clamp(0, 1);
}
