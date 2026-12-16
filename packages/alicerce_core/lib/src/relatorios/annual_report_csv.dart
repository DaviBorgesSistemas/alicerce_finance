import '../shared/money.dart';
import '../shared/month.dart';
import '../shared/spreadsheet_csv.dart';
import 'annual_report.dart';
import 'annual_wealth_report.dart';

/// O relatório anual numa planilha só, em blocos separados por uma linha
/// vazia: resumo, mês a mês, entradas e saídas por categoria, renda por
/// titular, patrimônio e investimentos em 31/12. Formato em
/// [SpreadsheetCsv].
abstract final class AnnualReportCsv {
  /// [monthLabel] escreve o mês como a tela (`dezembro de 2026`); o core não
  /// formata datas por extenso.
  static String build({
    required AnnualReport report,
    required AnnualWealthReport wealth,
    required String Function(Month month) monthLabel,
  }) => SpreadsheetCsv.build([
    ..._summaryLines(report),
    [],
    ..._monthLines(report, monthLabel),
    [],
    ..._groupLines('Entradas por categoria', report.incomeGroups, [
      ('Sem categoria', report.uncategorizedIncome),
    ]),
    [],
    ..._groupLines('Saídas por categoria', report.expenseGroups, [
      ('Sem categoria', report.uncategorizedExpense),
    ]),
    [],
    ..._personLines(report),
    [],
    ..._wealthLines(wealth),
  ]);

  /// `alicerce-relatorio-anual-2026.csv`.
  static String fileName(AnnualReport report) =>
      'alicerce-relatorio-anual-${report.year}.csv';

  static List<List<String>> _summaryLines(AnnualReport report) => [
    ['Resumo de ${report.year}${report.isInProgress ? ' (até hoje)' : ''}'],
    ['Entradas', _amount(report.income)],
    ['Saídas', _amount(report.expense)],
    ['Resultado', _amount(report.net)],
  ];

  static List<List<String>> _monthLines(
    AnnualReport report,
    String Function(Month month) monthLabel,
  ) => [
    ['Mês a mês'],
    ['Mês', 'Entradas', 'Saídas', 'Resultado'],
    for (final month in report.months)
      [
        '${monthLabel(month.month)}${month.isInProgress ? ' (em andamento)' : ''}',
        _amount(month.income),
        _amount(month.expense),
        _amount(month.net),
      ],
  ];

  /// [extras] são linhas soltas ao fim (os lançamentos sem categoria); as
  /// de valor zero não saem.
  static List<List<String>> _groupLines(
    String title,
    List<AnnualGroupTotal> groups,
    List<(String, Money)> extras,
  ) => [
    [title],
    ['Classificação', 'Categoria', 'Total no ano'],
    for (final group in groups)
      for (final category in group.categories)
        [
          SpreadsheetCsv.text(group.group.name),
          SpreadsheetCsv.text(category.category.name),
          _amount(category.total),
        ],
    for (final (name, amount) in extras)
      if (!amount.isZero) ['', name, _amount(amount)],
  ];

  static List<List<String>> _personLines(AnnualReport report) => [
    ['Renda por titular'],
    ['Titular', 'Renda no ano'],
    for (final row in report.holderIncomes)
      [SpreadsheetCsv.text(row.person.name), _amount(row.total)],
    if (report.unassignedIncome case final unassigned?)
      ['Sem titular', _amount(unassigned)],
  ];

  static List<List<String>> _wealthLines(AnnualWealthReport wealth) {
    final year = wealth.year;
    final previousYear = year - 1;
    final netWorth = wealth.netWorth;
    final previous = wealth.previousNetWorth;
    return [
      ['Patrimônio'],
      ['', '31/12/$previousYear', '31/12/$year'],
      [
        'Ativos',
        _optionalAmount(previous?.assets),
        _optionalAmount(netWorth?.assets),
      ],
      [
        'Dívidas',
        _optionalAmount(previous?.debts),
        _optionalAmount(netWorth?.debts),
      ],
      [
        'Patrimônio líquido',
        _optionalAmount(previous?.net),
        _optionalAmount(netWorth?.net),
      ],
      [],
      ['Investimentos'],
      ['Produto', 'Instituição', '31/12/$previousYear', '31/12/$year'],
      for (final position in wealth.investments)
        [
          SpreadsheetCsv.text(position.investment.product),
          SpreadsheetCsv.text(position.institutionName),
          _amount(position.previousBalance),
          _amount(position.balance),
        ],
    ];
  }

  static String _amount(Money value) => SpreadsheetCsv.amount(value);

  static String _optionalAmount(Money? value) =>
      value == null ? '' : SpreadsheetCsv.amount(value);
}
