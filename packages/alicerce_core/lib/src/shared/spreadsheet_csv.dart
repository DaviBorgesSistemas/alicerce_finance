import 'money.dart';

/// Texto CSV para abrir no Excel em português: separador `;`, valores com
/// vírgula (`-1234,56`), datas `13/12/2026`, UTF-8 com marca de ordem de
/// bytes para os acentos aparecerem certos.
///
/// ```dart
/// SpreadsheetCsv.build([
///   ['Mês', 'Entradas'],
///   ['dezembro de 2026', SpreadsheetCsv.amount(const Money.fromCents(123456))],
/// ]);
/// ```
abstract final class SpreadsheetCsv {
  static const _byteOrderMark = '﻿';
  static const _lineBreak = '\r\n';
  static const _separator = ';';

  /// Junta as linhas (cada uma, uma lista de células já formatadas). Uma
  /// linha vazia separa blocos.
  static String build(Iterable<List<String>> lines) {
    final body = lines.map((cells) => cells.map(_escape).join(_separator));
    return '$_byteOrderMark${body.join(_lineBreak)}$_lineBreak';
  }

  static String date(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';

  /// `-1234,56`, sem separador de milhar, para a planilha entender como número.
  static String amount(Money value) {
    final cents = value.cents.abs();
    final reais = cents ~/ 100;
    final remainder = (cents % 100).toString().padLeft(2, '0');
    return '${value.isNegative ? '-' : ''}$reais,$remainder';
  }

  /// Texto que começa com `=`, `+`, `-`, `@`, tabulação ou quebra de linha
  /// seria executado como fórmula pela planilha; o apóstrofo o mantém como
  /// texto. Descrições vêm de extratos de bancos, e nomes de categoria e de
  /// tag são digitados: nenhum deles é confiável.
  static String text(String value) {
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
