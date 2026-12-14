import 'backup_document.dart';

/// Backup e exportação dos dados da família. Falhas de arquivo são
/// [BackupFailure]; nada chega pela metade ao banco.
abstract interface class BackupRepository {
  /// Todos os dados da família, inclusive o que foi excluído (a exclusão
  /// também vale na restauração), prontos para virar o arquivo de backup.
  Future<BackupDocument> export();

  /// Substitui **todos** os dados deste computador pelos do [backup], de uma
  /// vez: se algo falhar, nada muda. Lança [InconsistentBackup] se os dados
  /// não fizerem sentido juntos.
  Future<void> restore(BackupDocument backup);

  /// Os lançamentos (sem os excluídos) como texto CSV para planilhas, do mais
  /// antigo ao mais novo. Não é um backup: não leva contas, metas nem o resto.
  Future<String> exportTransactionsCsv();
}
