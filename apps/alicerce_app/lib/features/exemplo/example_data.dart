import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:flutter/services.dart';

/// O arquivo com a família de exemplo (3 meses de lançamentos, contas e
/// cartões), gerado do protótipo em `docs/prototipo/alicerce`.
const exampleAssetPath = 'assets/exemplo/familia-exemplo.json';

/// Lê a família de exemplo e a converte para o formato de backup do
/// Alicerce, em centavos e com ids novos, pronta para [SessionController].
Future<BackupDocument> loadExampleDocument(
  AssetBundle bundle, {
  required DateTime now,
}) async {
  final text = await bundle.loadString(exampleAssetPath);
  return PrototypeBackup.convert(
    text,
    schemaVersion: currentSchemaVersion,
    now: now,
  ).document;
}
