import 'card_statement_placement.dart';
import 'statement_account_hint.dart';
import 'statement_reading.dart';

/// Quantos lançamentos de um arquivo são novos e quantos já existem.
final class StatementImportPreview {
  const StatementImportPreview({
    required this.newCount,
    required this.duplicateCount,
    required this.isFileAlreadyImported,
    this.correctedCount = 0,
  });

  final int newCount;
  final int duplicateCount;

  /// Dos que já existem, quantos estão na fatura errada, segundo o arquivo.
  final int correctedCount;

  /// O mesmo arquivo (mesmo conteúdo) já foi importado para estes destinos.
  final bool isFileAlreadyImported;
}

/// O que a importação gravou.
final class StatementImportResult {
  const StatementImportResult({
    required this.batchIds,
    required this.insertedCount,
    required this.duplicateCount,
    required this.categorizedCount,
    this.correctedCount = 0,
  });

  /// Ids dos lotes (`import_batches`) que marcam os lançamentos importados:
  /// um por conta ou cartão.
  final List<String> batchIds;
  final int insertedCount;
  final int duplicateCount;

  /// Dos lançamentos gravados, quantos já entraram com categoria, pelas
  /// regras de categorização.
  final int categorizedCount;

  /// Lançamentos que já existiam e mudaram de fatura.
  final int correctedCount;
}

/// Grava no banco os lançamentos lidos de um extrato, sem repetir os que já
/// foram importados.
abstract interface class StatementImportRepository {
  /// Conta o que a importação de [entriesByMeans] gravaria, sem gravar.
  /// [fileSha256] é a impressão digital do arquivo, se houver.
  Future<StatementImportPreview> preview(
    EntriesByMeans entriesByMeans, {
    StatementFilePeriod? cardPeriod,
    String? fileSha256,
  });

  /// Grava os lançamentos novos, cada um na sua conta ou cartão. Ou grava em
  /// todos os destinos ou, se algo falhar, em nenhum.
  /// Os que já existem (mesmo identificador do banco, ou mesma data, valor e
  /// descrição) são ignorados, mesmo se o usuário os excluiu depois.
  ///
  /// Num cartão, [cardPeriod] diz de que fatura são os lançamentos. Os que já
  /// existem em outra fatura são corrigidos, porque vale o que o banco diz.
  ///
  /// Lança [StateError] se alguma conta ou cartão não existir.
  Future<StatementImportResult> import({
    required EntriesByMeans entriesByMeans,
    required StatementSource source,
    StatementFilePeriod? cardPeriod,
    String? fileName,
    String? fileSha256,
  });
}
