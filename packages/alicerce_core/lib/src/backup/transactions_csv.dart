import '../shared/money.dart';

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

/// Texto CSV dos lançamentos para abrir no Excel em português: separador
/// `;`, valores com vírgula (`-1234,56`), datas `13/12/2026`, UTF-8 com
/// marca de ordem de bytes para os acentos aparecerem certos.
abstract final class TransactionsCsv {
  static const _byteOrderMark = '﻿';
  static const _lineBreak = '\r\n';
  static const _separator = ';';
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

  static String build(Iterable<TransactionExportRow> rows) {
    final lines = [
      _header,
      for (final row in rows)
        [
          _date(row.date),
          _text(row.merchant),
          _text(row.description),
          _text(row.categoryName),
          _text(row.groupName),
          _text(row.meansName),
          _amount(row.amount),
          row.installmentLabel,
          _text(row.tags.join(', ')),
          _text(row.notes),
        ],
    ];
    final body = lines.map((cells) => cells.map(_escape).join(_separator));
    return '$_byteOrderMark${body.join(_lineBreak)}$_lineBreak';
  }

  static String _date(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';

  /// `-1234,56`, sem separador de milhar, para a planilha entender como número.
  static String _amount(Money value) {
    final cents = value.cents.abs();
    final reais = cents ~/ 100;
    final remainder = (cents % 100).toString().padLeft(2, '0');
    return '${value.isNegative ? '-' : ''}$reais,$remainder';
  }

  /// Texto que começa com `=`, `+`, `-`, `@`, tabulação ou quebra de linha
  /// seria executado como fórmula pela planilha; o apóstrofo o mantém como
  /// texto. Descrições vêm de extratos de bancos, que não são confiáveis.
  static String _text(String value) {
    const formulaStarts = ['=', '+', '-', '@', '\t', '\r', '\n'];
    final isFormula = formulaStarts.any(value.startsWith);
    return isFormula ? "'$value" : value;
  }

  static String _escape(String cell) {
    final needsQuotes =
        cell.contains(_separator) ||
        cell.contains('"') ||
        cell.contains('\n') ||
        cell.contains('\r');
    return needsQuotes ? '"${cell.replaceAll('"', '""')}"' : cell;
  }
}
