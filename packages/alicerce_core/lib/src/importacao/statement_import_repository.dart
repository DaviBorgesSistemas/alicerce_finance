import '../lancamentos/payment_means.dart';
import 'statement_entry.dart';
import 'statement_reading.dart';

/// Quantos lançamentos de um arquivo são novos e quantos já existem.
final class StatementImportPreview {
  const StatementImportPreview({
    required this.newCount,
    required this.duplicateCount,
    required this.isFileAlreadyImported,
  });

  final int newCount;
  final int duplicateCount;

  /// O mesmo arquivo (mesmo conteúdo) já foi importado para este destino.
  final bool isFileAlreadyImported;
}

/// O que a importação gravou.
final class StatementImportResult {
  const StatementImportResult({
    required this.batchId,
    required this.insertedCount,
    required this.duplicateCount,
    required this.categorizedCount,
  });

  /// Id do lote (`import_batches`), que marca os lançamentos importados.
  final String batchId;
  final int insertedCount;
  final int duplicateCount;

  /// Dos lançamentos gravados, quantos já entraram com categoria, pelas
  /// regras de categorização.
  final int categorizedCount;
}

/// Grava no banco os lançamentos lidos de um extrato, sem repetir os que já
/// foram importados.
abstract interface class StatementImportRepository {
  /// Conta o que a importação de [entries] em [means] gravaria, sem gravar.
  /// [fileSha256] é a impressão digital do arquivo, se houver.
  Future<StatementImportPreview> preview(
    PaymentMeans means,
    List<StatementEntry> entries, {
    String? fileSha256,
  });

  /// Grava os lançamentos novos de [entries] em [means], num só lote.
  /// Os que já existem (mesmo identificador do banco, ou mesma data, valor e
  /// descrição) são ignorados, mesmo se o usuário os excluiu depois.
  ///
  /// Lança [StateError] se a conta ou o cartão não existirem.
  Future<StatementImportResult> import({
    required PaymentMeans means,
    required StatementSource source,
    required List<StatementEntry> entries,
    String? fileName,
    String? fileSha256,
  });
}
