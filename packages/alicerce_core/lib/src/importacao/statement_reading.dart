import '../shared/money.dart';
import 'statement_entry.dart';

/// O formato do arquivo.
enum StatementSource {
  csv('csv'),
  ofx('ofx'),
  spreadsheet('planilha');

  const StatementSource(this.storedValue);

  /// O valor gravado em `import_batches.source`.
  final String storedValue;
}

/// Uma linha do arquivo que não pôde ser lida, para mostrar ao usuário.
final class StatementIssue {
  const StatementIssue({required this.lineNumber, required this.message});

  /// Posição da linha no arquivo, começando em 1.
  final int lineNumber;
  final String message;
}

/// O que foi lido de um arquivo de extrato: os lançamentos e as linhas
/// ignoradas.
final class StatementReading {
  const StatementReading({
    required this.source,
    required this.profileName,
    required this.entries,
    this.issues = const [],
  });

  final StatementSource source;

  /// Como o arquivo foi entendido: "Nubank (conta)", "OFX"...
  final String profileName;
  final List<StatementEntry> entries;
  final List<StatementIssue> issues;

  bool get isEmpty => entries.isEmpty;

  /// Soma das entradas (valores positivos).
  Money get totalIncome => Money.sum(
    entries.map((entry) => entry.amount).where((amount) => amount.isPositive),
  );

  /// Soma das saídas, como número negativo.
  Money get totalExpense => Money.sum(
    entries.map((entry) => entry.amount).where((amount) => amount.isNegative),
  );

  /// Primeira e última data, para a prévia ("de 01/12 a 31/12"); `null` se
  /// não há lançamentos.
  (DateTime first, DateTime last)? get period {
    if (entries.isEmpty) return null;
    final dates = entries.map((entry) => entry.date);
    return (
      dates.reduce((a, b) => a.isBefore(b) ? a : b),
      dates.reduce((a, b) => a.isAfter(b) ? a : b),
    );
  }
}
