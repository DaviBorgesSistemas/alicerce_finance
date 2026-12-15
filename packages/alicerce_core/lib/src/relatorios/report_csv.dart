import '../shared/money.dart';
import '../shared/month.dart';
import '../shared/spreadsheet_csv.dart';
import 'cash_flow_report.dart';
import 'category_trend_report.dart';
import 'tag_total.dart';

/// O relatório do período numa planilha só, em blocos separados por uma
/// linha vazia: fluxo de caixa, saídas por categoria, entradas por
/// categoria e tags. Formato em [SpreadsheetCsv].
abstract final class ReportCsv {
  /// [monthLabel] escreve o mês como a tela (`dezembro de 2026`); o core
  /// não formata datas por extenso.
  static String build({
    required CashFlowReport cashFlow,
    required CategoryTrendReport expenses,
    required CategoryTrendReport income,
    required List<TagTotal> tags,
    required String Function(Month month) monthLabel,
  }) => SpreadsheetCsv.build([
    ..._cashFlowLines(cashFlow, monthLabel),
    [],
    ..._trendLines('Saídas por categoria', expenses, monthLabel),
    [],
    ..._trendLines('Entradas por categoria', income, monthLabel),
    [],
    ..._tagLines(tags),
  ]);

  /// `alicerce-relatorio-2026-06-a-2026-12.csv`.
  static String fileName(CashFlowReport cashFlow) {
    final months = cashFlow.months;
    final first = months.isEmpty ? cashFlow.period.first : months.first.month;
    return 'alicerce-relatorio-$first-a-${cashFlow.period.last}.csv';
  }

  static const _inProgressNote = ' (em andamento)';

  static List<List<String>> _cashFlowLines(
    CashFlowReport cashFlow,
    String Function(Month month) monthLabel,
  ) => [
    ['Fluxo de caixa'],
    ['Mês', 'Entradas', 'Saídas', 'Resultado'],
    for (final month in cashFlow.months)
      [
        '${monthLabel(month.month)}${month.isInProgress ? _inProgressNote : ''}',
        _amount(month.income),
        _amount(month.expense),
        _amount(month.net),
      ],
  ];

  static List<List<String>> _trendLines(
    String title,
    CategoryTrendReport trend,
    String Function(Month month) monthLabel,
  ) => [
    [title],
    [
      'Categoria',
      'Classificação',
      for (final month in trend.months) monthLabel(month),
      'Média dos meses fechados',
    ],
    for (final row in trend.rows)
      [
        SpreadsheetCsv.text(row.category.name),
        SpreadsheetCsv.text(row.category.group.name),
        for (final amount in row.amounts) _amount(amount),
        _optionalAmount(row.average),
      ],
  ];

  static List<List<String>> _tagLines(List<TagTotal> tags) => [
    ['Tags'],
    ['Tag', 'Lançamentos', 'Entradas', 'Saídas'],
    for (final tag in tags)
      [
        SpreadsheetCsv.text(tag.name),
        '${tag.transactionCount}',
        _amount(tag.income),
        _amount(tag.expense),
      ],
  ];

  static String _amount(Money value) => SpreadsheetCsv.amount(value);

  static String _optionalAmount(Money? value) =>
      value == null ? '' : SpreadsheetCsv.amount(value);
}
