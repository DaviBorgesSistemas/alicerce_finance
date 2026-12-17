import 'package:alicerce_core/alicerce_core.dart';

/// "12 lançamentos importados · 3 já existiam · 5 sem categoria".
String importResultMessage(StatementImportResult result) {
  final imported = result.insertedCount == 1
      ? '1 lançamento importado'
      : '${result.insertedCount} lançamentos importados';
  final uncategorizedCount = result.insertedCount - result.categorizedCount;
  return [
    imported,
    if (result.duplicateCount > 0)
      result.duplicateCount == 1
          ? '1 já existia'
          : '${result.duplicateCount} já existiam',
    if (result.correctedCount > 0)
      result.correctedCount == 1
          ? '1 com a fatura corrigida'
          : '${result.correctedCount} com a fatura corrigida',
    if (uncategorizedCount > 0) '$uncategorizedCount sem categoria',
  ].join(' · ');
}
