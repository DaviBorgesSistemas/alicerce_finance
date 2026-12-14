import 'package:alicerce_core/alicerce_core.dart';

import 'statement_values.dart';

/// Lê extratos OFX, tanto o 1.x dos bancos brasileiros (tags SGML sem
/// fechamento: `<TRNAMT>-25.00`) quanto o 2.x (XML).
///
/// O arquivo é só texto: nada nele é executado e só os campos de cada
/// lançamento (`STMTTRN`) são lidos. O sinal do valor é o do arquivo (saída
/// negativa), tanto em conta quanto em cartão.
StatementReading readOfxStatement(String text, {bool invertSigns = false}) {
  if (!_ofxRoot.hasMatch(text)) {
    throw const StatementFileUnrecognized(
      'Este arquivo não parece um extrato OFX. Baixe de novo no banco, '
      'escolhendo o formato OFX.',
    );
  }
  final entries = <StatementEntry>[];
  final issues = <StatementIssue>[];
  for (final block in _transactionBlocks(text)) {
    final fields = _fieldsOf(block.text);
    final lineNumber = _lineNumberAt(text, block.offset);
    final date = _readDate(fields['DTPOSTED']);
    final amount = _readAmount(fields['TRNAMT']);
    if (date == null) {
      issues.add(_issue(lineNumber, 'Data inválida.'));
      continue;
    }
    if (amount == null) {
      issues.add(_issue(lineNumber, 'Valor inválido.'));
      continue;
    }
    if (amount.cents == 0) {
      issues.add(_issue(lineNumber, 'Valor zero ignorado.'));
      continue;
    }
    entries.add(
      StatementEntry(
        date: date,
        amount: invertSigns ? -amount : amount,
        description: _descriptionOf(fields),
        externalId: _nonEmpty(fields['FITID']),
      ),
    );
  }
  return StatementReading(
    source: StatementSource.ofx,
    profileName: 'OFX',
    entries: entries,
    issues: issues,
  );
}

/// Os trechos entre `<STMTTRN>` e o fim do lançamento. No OFX 1.x o fim pode
/// ser `</STMTTRN>`, o próximo `<STMTTRN>` ou o fim da lista.
Iterable<({String text, int offset})> _transactionBlocks(String text) sync* {
  final starts = _transactionStart.allMatches(text).toList();
  for (var index = 0; index < starts.length; index++) {
    final begin = starts[index].end;
    final nextStart = index + 1 < starts.length
        ? starts[index + 1].start
        : text.length;
    final close = _transactionEnd.firstMatch(text.substring(begin, nextStart));
    final end = close == null ? nextStart : begin + close.start;
    yield (text: text.substring(begin, end), offset: starts[index].start);
  }
}

Map<String, String> _fieldsOf(String block) => {
  for (final match in _field.allMatches(block))
    match.group(1)!.toUpperCase(): _decodeEntities(match.group(2)!.trim()),
};

String _descriptionOf(Map<String, String> fields) {
  final memo = _nonEmpty(fields['MEMO']);
  final name = _nonEmpty(fields['NAME']);
  return tidyStatementText(memo ?? name ?? '');
}

DateTime? _readDate(String? text) {
  if (text == null || text.length < 8) return null;
  final digits = text.substring(0, 8);
  if (!RegExp(r'^\d{8}$').hasMatch(digits)) return null;
  return parseStatementDate(
    '${digits.substring(0, 4)}-${digits.substring(4, 6)}-'
    '${digits.substring(6, 8)}',
  );
}

Money? _readAmount(String? text) =>
    text == null ? null : parseStatementAmount(text);

String? _nonEmpty(String? text) =>
    text == null || text.trim().isEmpty ? null : text.trim();

int _lineNumberAt(String text, int offset) =>
    '\n'.allMatches(text.substring(0, offset)).length + 1;

StatementIssue _issue(int lineNumber, String message) =>
    StatementIssue(lineNumber: lineNumber, message: message);

String _decodeEntities(String text) => text
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&apos;', "'")
    .replaceAll('&amp;', '&');

final _ofxRoot = RegExp(r'<OFX[\s>]|OFXHEADER', caseSensitive: false);
final _transactionStart = RegExp(r'<STMTTRN>', caseSensitive: false);
final _transactionEnd = RegExp(r'</STMTTRN>', caseSensitive: false);
final _field = RegExp(r'<([A-Za-z0-9.]+)>([^<\r\n]*)');
