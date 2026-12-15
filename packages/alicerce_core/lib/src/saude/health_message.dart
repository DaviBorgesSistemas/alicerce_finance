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
