import 'package:alicerce_core/alicerce_core.dart';

import '../../ui/format/formatters.dart';

/// Textos da tela Relatórios que dependem dos números.
abstract final class ReportTexts {
  static String rangeLabel(ReportRange range) =>
      '${range.closedMonthCount} meses';

  /// A faixa da taxa de poupança, dita em palavras (a cor nunca vai
  /// sozinha).
  static String savingsLevel(SavingsLevel level) => switch (level) {
    SavingsLevel.great => 'Ótima: 20% ou mais',
    SavingsLevel.good => 'Boa: entre 10% e 20%',
    SavingsLevel.low => 'Baixa: abaixo de 10%',
    SavingsLevel.negative => 'Gastos acima das entradas',
  };

  static String trendSortLabel(TrendSort sort) => switch (sort) {
    TrendSort.total => 'Maior total',
    TrendSort.change => 'Maior alta no último mês fechado',
    TrendSort.name => 'Nome (A–Z)',
  };

  /// De onde vêm as médias, para a legenda dos indicadores: "Média de 6
  /// meses fechados".
  static String closedMonthsBasis(CashFlowReport report) {
    final count = report.months
        .where((month) => !month.isInProgress && month.hasMovement)
        .length;
    return 'Média de ${Formatters.count(count, 'mês fechado', 'meses fechados')}';
  }

  /// O que o gráfico do fluxo de caixa mostra, em texto: para leitores de
  /// tela e para quem não distingue as cores.
  static String cashFlowSummary(CashFlowReport report) {
    final first = report.months.first.month;
    final last = report.months.last.month;
    final averageIncome = report.averageIncome;
    final averageExpense = report.averageExpense;
    final best = report.bestMonth;
    final period = first == last
        ? Formatters.month(last)
        : Formatters.monthRange(first, last);
    if (averageIncome == null || averageExpense == null || best == null) {
      return 'Fluxo de caixa de $period. Ainda não há mês fechado para '
          'calcular as médias.';
    }
    return 'Fluxo de caixa de $period. Nos meses fechados, entraram em '
        'média ${Formatters.money(averageIncome)} e saíram '
        '${Formatters.money(averageExpense)} por mês. O melhor resultado foi '
        'em ${Formatters.month(best.month)}: ${Formatters.money(best.net)}.';
  }

  /// A dica de um mês no gráfico.
  static String monthTooltip(CashFlowMonth month) {
    final inProgress = month.isInProgress ? ' (em andamento)' : '';
    return '${Formatters.monthTitle(month.month)}$inProgress\n'
        'Entradas: ${Formatters.money(month.income)}\n'
        'Saídas: ${Formatters.money(month.expense)}\n'
        'Resultado: ${Formatters.money(month.net)}';
  }
}
