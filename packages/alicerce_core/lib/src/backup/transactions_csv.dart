import '../shared/money.dart';
import '../shared/spreadsheet_csv.dart';

/// Um lançamento como vai para a planilha, já com os nomes (sem ids).
final class TransactionExportRow {
  const TransactionExportRow({
    required this.date,
    required this.merchant,
    required this.description,
    required this.categoryName,
    required this.groupName,
    required this.meansName,
    required this.amount,
    required this.installmentLabel,
    required this.tags,
    required this.notes,
  });

  final DateTime date;
  final String merchant;
  final String description;

  /// Vazio se o lançamento não tem categoria.
  final String categoryName;
  final String groupName;

  /// Conta ou cartão.
  final String meansName;

  /// Negativo = saída.
  final Money amount;

  /// "2/10", ou vazio à vista.
  final String installmentLabel;
  final List<String> tags;
  final String notes;
}

/// Texto CSV dos lançamentos para abrir no Excel em português (formato em
/// [SpreadsheetCsv]).
abstract final class TransactionsCsv {
  static const _header = [
    'Data',
    'Estabelecimento',
    'Descrição',
    'Categoria',
    'Classificação',
    'Conta ou cartão',
    'Valor',
    'Parcela',
    'Tags',
    'Observações',
  ];

  static String build(Iterable<TransactionExportRow> rows) =>
      SpreadsheetCsv.build([
        _header,
        for (final row in rows)
          [
            SpreadsheetCsv.date(row.date),
            SpreadsheetCsv.text(row.merchant),
            SpreadsheetCsv.text(row.description),
            SpreadsheetCsv.text(row.categoryName),
            SpreadsheetCsv.text(row.groupName),
            SpreadsheetCsv.text(row.meansName),
            SpreadsheetCsv.amount(row.amount),
            row.installmentLabel,
            SpreadsheetCsv.text(row.tags.join(', ')),
            SpreadsheetCsv.text(row.notes),
          ],
      ]);
}
