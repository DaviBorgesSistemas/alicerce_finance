import '../shared/money.dart';

/// Uma mensagem de um pilar da saúde financeira (SAU-05). Traz só os dados;
/// a tela escreve a frase e oferece a ação que resolve.
sealed class HealthMessage {
  const HealthMessage();

  HealthMessageLevel get level;
}

enum HealthMessageLevel { good, warning, bad }

/// Os gastos do plano cabem na renda: [spendingRatio] é gasto ÷ renda
/// (0,72 = 72%).
final class SpendingWithinIncome extends HealthMessage {
  const SpendingWithinIncome(this.spendingRatio);

  final double spendingRatio;

  @override
  HealthMessageLevel get level => HealthMessageLevel.good;
}

/// O plano gasta mais do que ganha: [excessRatio] é quanto passa da renda
/// (0,15 = 15% a mais).
final class SpendingAboveIncome extends HealthMessage {
  const SpendingAboveIncome(this.excessRatio);

  final double excessRatio;

  @override
  HealthMessageLevel get level => HealthMessageLevel.bad;
}

/// Dívidas e financiamentos pesam demais nos gastos do plano: [share] é a
/// parte deles nos gastos (0,18 = 18%).
final class HighDebtShare extends HealthMessage {
  const HighDebtShare(this.share);

  final double share;

  @override
  HealthMessageLevel get level => HealthMessageLevel.warning;
}

/// Há [count] lançamentos do mês sem categoria, que ficam fora das metas.
final class UncategorizedTransactions extends HealthMessage {
  const UncategorizedTransactions(this.count);

  final int count;

  @override
  HealthMessageLevel get level => HealthMessageLevel.warning;
}

/// A família não tem saldo devedor registrado.
final class NoDebts extends HealthMessage {
  const NoDebts();

  @override
  HealthMessageLevel get level => HealthMessageLevel.good;
}

/// As dívidas somam [debtsTotal], que é [shareOfAssets] dos ativos (0,3 =
/// 30%).
final class DebtsOverAssets extends HealthMessage {
  const DebtsOverAssets({
    required this.debtsTotal,
    required this.shareOfAssets,
  });

  final Money debtsTotal;
  final double shareOfAssets;

  @override
  HealthMessageLevel get level => HealthMessageLevel.warning;
}

/// [share] dos ativos está investido, isto é, gerando renda (0,6 = 60%).
final class IncomeGeneratingAssets extends HealthMessage {
  const IncomeGeneratingAssets(this.share);

  /// Acima disto, a parte investida é considerada boa.
  static const goodShare = 0.6;

  final double share;

  @override
  HealthMessageLevel get level =>
      share > goodShare ? HealthMessageLevel.good : HealthMessageLevel.warning;
}

/// Níveis das mensagens de "quanto já está guardado": cheio é bom; pela
/// metade ou mais pede atenção; menos que isso é ruim.
HealthMessageLevel _fundedLevel(double ratio) {
  const attentionRatio = 0.5;
  if (ratio >= 1) return HealthMessageLevel.good;
  return ratio >= attentionRatio
      ? HealthMessageLevel.warning
      : HealthMessageLevel.bad;
}

/// [ratio] da meta da reserva de emergência está alocado (0,5 = 50%; passa
/// de 1 se sobrou).
final class EmergencyReserveFunded extends HealthMessage {
  const EmergencyReserveFunded(this.ratio);

  final double ratio;

  @override
  HealthMessageLevel get level => _fundedLevel(ratio);
}

/// O patrimônio projetado para a aposentadoria cobre [ratio] do capital
/// necessário (0,5 = 50%; passa de 1 se sobrar).
final class RetirementCapitalFunded extends HealthMessage {
  const RetirementCapitalFunded(this.ratio);

  final double ratio;

  @override
  HealthMessageLevel get level => _fundedLevel(ratio);
}

/// Para chegar ao capital necessário, a família precisa investir
/// [monthlyContribution] por mês até os [retireAge] anos.
final class RetirementContributionNeeded extends HealthMessage {
  const RetirementContributionNeeded({
    required this.monthlyContribution,
    required this.retireAge,
  });

  final Money monthlyContribution;
  final int retireAge;

  @override
  HealthMessageLevel get level => HealthMessageLevel.warning;
}

/// [ratio] do valor necessário dos projetos de curto prazo (até 2 anos) já
/// está guardado (0,5 = 50%; no máximo 1).
final class ShortTermProjectsFunded extends HealthMessage {
  const ShortTermProjectsFunded(this.ratio);

  final double ratio;

  @override
  HealthMessageLevel get level => _fundedLevel(ratio);
}

/// A poupança do plano nos próximos 6 anos ([projectedSavings]) cobre o que
/// os projetos do prazo ainda precisam ([neededByProjects]) (SAU-10).
final class SavingsCoverProjects extends HealthMessage {
  const SavingsCoverProjects({
    required this.projectedSavings,
    required this.neededByProjects,
  });

  final Money projectedSavings;
  final Money neededByProjects;

  @override
  HealthMessageLevel get level => HealthMessageLevel.good;
}

/// A poupança do plano nos próximos 6 anos não cobre o que os projetos do
/// prazo ainda precisam (SAU-10). Sem poupança nenhuma é ruim; com alguma,
/// pede atenção.
final class SavingsShortOfProjects extends HealthMessage {
  const SavingsShortOfProjects({
    required this.projectedSavings,
    required this.neededByProjects,
  });

  final Money projectedSavings;
  final Money neededByProjects;

  @override
  HealthMessageLevel get level => projectedSavings.isPositive
      ? HealthMessageLevel.warning
      : HealthMessageLevel.bad;
}
