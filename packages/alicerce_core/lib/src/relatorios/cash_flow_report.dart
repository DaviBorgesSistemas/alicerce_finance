import '../categorias/category.dart';
import '../lancamentos/month_summary.dart';
import '../shared/money.dart';
import '../shared/month.dart';
import 'category_month_total.dart';
import 'report_period.dart';

/// Fluxo de caixa de um período: entradas, saídas e resultado de cada mês,
/// e os indicadores do período (regras do protótipo,
/// `docs/prototipo/alicerce/js/pages/relatorios.js`).
///
/// - Conta como as telas do mês ([MonthSummary]): a classificação neutra
///   fica fora e o lançamento sem categoria conta pelo sinal.
/// - O período começa no primeiro mês com lançamentos, se ele vier depois
///   do início escolhido (família que começou há pouco).
/// - Médias, taxa de poupança e melhor mês usam só os meses **fechados**
///   (o mês atual fica de fora, decidido em 15/12/2026). As médias contam
///   só os meses com alguma entrada ou saída.
final class CashFlowReport {
  const CashFlowReport._({
    required this.period,
    required this.months,
    required this.averageIncome,
    required this.averageExpense,
    required this.savingsRate,
    required this.bestMonth,
  });

  factory CashFlowReport.build({
    required ReportPeriod period,
    required Iterable<CategoryMonthTotal> totals,
    required Map<String, Category> categoriesById,
  }) {
    final summaries = _summariesByMonth(totals, categoriesById);
    final firstWithData = _earliest(summaries.keys);
    final months = firstWithData == null
        ? const <CashFlowMonth>[]
        : [
            for (final month in period.months)
              if (!month.isBefore(firstWithData))
                CashFlowMonth(
                  month: month,
                  summary: summaries[month] ?? MonthSummary.empty,
                  isInProgress: month == period.currentMonth,
                ),
          ];
    final closedWithMovement = [
      for (final month in months)
        if (!month.isInProgress && month.hasMovement) month,
    ];
    return CashFlowReport._(
      period: period,
      months: months,
      averageIncome: _average(closedWithMovement, (month) => month.income),
      averageExpense: _average(closedWithMovement, (month) => month.expense),
      savingsRate: _savingsRate(closedWithMovement),
      bestMonth: _best(closedWithMovement),
    );
  }

  final ReportPeriod period;

  /// Do mais antigo ao mês atual (o último), a partir do primeiro mês com
  /// lançamentos. Vazia se não há lançamentos no período.
  final List<CashFlowMonth> months;

  /// Entrada média por mês fechado; `null` se nenhum mês fechado teve
  /// movimento.
  final Money? averageIncome;

  /// Saída média por mês fechado, positiva; `null` como [averageIncome].
  final Money? averageExpense;

  /// Parte das entradas dos meses fechados que sobrou (0,25 = 25%);
  /// negativa se gastaram mais do que entrou; `null` sem entradas.
  final double? savingsRate;

  /// O mês fechado com o maior resultado (no empate, o mais antigo).
  final CashFlowMonth? bestMonth;

  bool get isEmpty => months.isEmpty;

  /// Os lançamentos começam depois do início do período: a tela avisa que
  /// não há nada antes do primeiro mês mostrado.
  bool get startsAfterPeriodStart =>
      months.isNotEmpty && months.first.month.isAfter(period.first);

  SavingsLevel? get savingsLevel {
    final rate = savingsRate;
    return rate == null ? null : SavingsLevel.of(rate);
  }

  static Map<Month, MonthSummary> _summariesByMonth(
    Iterable<CategoryMonthTotal> totals,
    Map<String, Category> categoriesById,
  ) {
    final summaries = <Month, MonthSummary>{};
    for (final total in totals) {
      final current = summaries[total.month] ?? MonthSummary.empty;
      final isNeutral = categoriesById[total.categoryId]?.isNeutral ?? false;
      summaries[total.month] = isNeutral
          ? current
          : MonthSummary(
              income: current.income + total.income,
              expense: current.expense + total.expense,
            );
    }
    return summaries;
  }

  static Month? _earliest(Iterable<Month> months) => months.isEmpty
      ? null
      : months.reduce(
          (earliest, month) => month.isBefore(earliest) ? month : earliest,
        );

  static Money? _average(
    List<CashFlowMonth> months,
    Money Function(CashFlowMonth month) amountOf,
  ) => months.isEmpty
      ? null
      : Money.sum(months.map(amountOf)).dividedBy(months.length);

  static double? _savingsRate(List<CashFlowMonth> months) {
    final income = Money.sum(months.map((month) => month.income));
    if (!income.isPositive) return null;
    final net = Money.sum(months.map((month) => month.net));
    return net.cents / income.cents;
  }

  static CashFlowMonth? _best(List<CashFlowMonth> months) {
    CashFlowMonth? best;
    for (final month in months) {
      if (best == null || month.net > best.net) best = month;
    }
    return best;
  }
}

/// Um mês do fluxo de caixa.
final class CashFlowMonth {
  const CashFlowMonth({
    required this.month,
    required this.summary,
    required this.isInProgress,
  });

  final Month month;
  final MonthSummary summary;

  /// O mês atual: ainda pode receber lançamentos e fica fora das médias.
  final bool isInProgress;

  Money get income => summary.income;
  Money get expense => summary.expense;
  Money get net => summary.net;

  bool get hasMovement => !income.isZero || !expense.isZero;

  /// Parte da entrada que sobrou no mês; `null` sem entradas.
  double? get savingsRate =>
      income.isPositive ? net.cents / income.cents : null;
}

/// Como está a taxa de poupança (faixas do protótipo).
enum SavingsLevel {
  /// 20% ou mais.
  great,

  /// De 10% a 20%.
  good,

  /// Abaixo de 10%.
  low,

  /// Gastaram mais do que entrou.
  negative;

  static const _greatFrom = 0.2;
  static const _goodFrom = 0.1;

  static SavingsLevel of(double rate) {
    if (rate >= _greatFrom) return great;
    if (rate >= _goodFrom) return good;
    if (rate >= 0) return low;
    return negative;
  }
}
