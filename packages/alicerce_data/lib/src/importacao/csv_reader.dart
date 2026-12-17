import 'package:alicerce_core/alicerce_core.dart';
import 'package:csv/csv.dart';

import 'csv_profiles.dart';
import 'statement_values.dart';

/// Quantas linhas do começo se olha atrás do cabeçalho: alguns bancos
/// escrevem título e dados da conta antes da tabela.
const _headerSearchRows = 20;

/// Lê um extrato CSV: acha o cabeçalho, escolhe o perfil que o reconhece e
/// converte cada linha. O separador (`,` ou `;`) é detectado.
///
/// [isForCreditCard] escolhe os perfis de cartão (gastos positivos) ou de
/// conta (gastos negativos). [invertSigns] vira todos os sinais.
/// [cardDueMonth] é o mês da fatura, se o nome do arquivo o informa.
StatementReading readCsvStatement(
  String text, {
  required bool isForCreditCard,
  bool invertSigns = false,
  Month? cardDueMonth,
}) {
  final rows = Csv(skipEmptyLines: false).decode(text);
  final target = isForCreditCard ? CsvTarget.creditCard : CsvTarget.account;
  final match = _findHeader(rows, target);
  if (match == null) {
    throw const StatementFileUnrecognized(
      'Não encontrei as colunas de data, descrição e valor neste CSV. '
      'Confira se é o extrato do banco e se a primeira linha tem os nomes '
      'das colunas.',
    );
  }
  final (:profile, :columns, :headerIndex) = match;

  final entries = <StatementEntry>[];
  final issues = <StatementIssue>[];
  for (var index = headerIndex + 1; index < rows.length; index++) {
    final cells = [for (final cell in rows[index]) '$cell'.trim()];
    if (cells.every((cell) => cell.isEmpty)) continue;
    final lineNumber = index + 1;
    final result = _readRow(cells, columns, profile, invertSigns: invertSigns);
    switch (result) {
      case _RowRead(:final entry):
        entries.add(entry);
      case _RowProblem(:final message):
        issues.add(StatementIssue(lineNumber: lineNumber, message: message));
    }
  }
  final reading = StatementReading(
    source: StatementSource.csv,
    profileName: profile.name,
    entries: entries,
    issues: issues,
  );
  final period = reading.period;
  if (cardDueMonth == null || period == null) return reading;
  return StatementReading(
    source: reading.source,
    profileName: reading.profileName,
    entries: entries,
    issues: issues,
    cardPeriod: StatementFilePeriod(
      firstDay: period.$1,
      lastDay: period.$2,
      dueMonth: cardDueMonth,
    ),
  );
}

({CsvProfile profile, CsvColumns columns, int headerIndex})? _findHeader(
  List<List<dynamic>> rows,
  CsvTarget target,
) {
  final candidates = csvProfiles.where((profile) => profile.target == target);
  final searchEnd = rows.length < _headerSearchRows
      ? rows.length
      : _headerSearchRows;
  for (var index = 0; index < searchEnd; index++) {
    final header = [for (final cell in rows[index]) normalizeHeader('$cell')];
    for (final profile in candidates) {
      final columns = profile.findColumns(header);
      if (columns != null) {
        return (profile: profile, columns: columns, headerIndex: index);
      }
    }
  }
  return null;
}

sealed class _RowResult {
  const _RowResult();
}

final class _RowRead extends _RowResult {
  const _RowRead(this.entry);

  final StatementEntry entry;
}

final class _RowProblem extends _RowResult {
  const _RowProblem(this.message);

  final String message;
}

_RowResult _readRow(
  List<String> cells,
  CsvColumns columns,
  CsvProfile profile, {
  required bool invertSigns,
}) {
  final date = parseStatementDate(_cell(cells, columns.date));
  if (date == null) {
    return _RowProblem('Data inválida: "${_cell(cells, columns.date)}".');
  }
  final amount = _readAmount(cells, columns, profile);
  if (amount == null) return const _RowProblem('Valor inválido.');
  if (amount.cents == 0) return const _RowProblem('Valor zero ignorado.');

  final description = tidyStatementText(
    _distinctTexts([
      for (final index in columns.descriptions) _cell(cells, index),
    ]).join(' - '),
  );
  final id = columns.id == null ? '' : _cell(cells, columns.id!);
  return _RowRead(
    StatementEntry(
      date: date,
      amount: invertSigns ? -amount : amount,
      description: description,
      externalId: id.isEmpty ? null : id,
    ),
  );
}

/// O valor com o sinal do app: saída negativa, entrada positiva.
Money? _readAmount(List<String> cells, CsvColumns columns, CsvProfile profile) {
  if (columns.amount case final amountColumn?) {
    final amount = parseStatementAmount(_cell(cells, amountColumn));
    if (amount == null) return null;
    return profile.expenseSign == ExpenseSign.positive ? -amount : amount;
  }
  final income = _optionalAmount(_cell(cells, columns.income!));
  final expense = _optionalAmount(_cell(cells, columns.expense!));
  if (income == null || expense == null) return null;
  return income.abs() - expense.abs();
}

/// Célula vazia numa coluna de entrada ou saída vale zero.
Money? _optionalAmount(String text) =>
    text.isEmpty ? Money.zero : parseStatementAmount(text);

String _cell(List<String> cells, int index) =>
    index < cells.length ? cells[index] : '';

List<String> _distinctTexts(List<String> texts) {
  final distinct = <String>[];
  for (final text in texts) {
    if (text.isNotEmpty && !distinct.contains(text)) distinct.add(text);
  }
  return distinct;
}
