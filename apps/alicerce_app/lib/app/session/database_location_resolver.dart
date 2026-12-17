import 'package:alicerce_data/alicerce_data.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Onde o banco da família fica em cada plataforma.
///
/// No Windows é `%APPDATA%\Alicerce`. No celular, a pasta privada do app (no
/// Android, `files/`; no iOS, `Library/Application Support`), que nenhum outro
/// app lê. Na web é um banco do navegador. Quem chama não precisa saber a
/// diferença.
Future<DatabaseLocation> resolveDatabaseLocation() async {
  final isDesktopOrBrowser =
      kIsWeb || defaultTargetPlatform == TargetPlatform.windows;
  if (isDesktopOrBrowser) return defaultDatabaseLocation();
  final privateFolder = await getApplicationSupportDirectory();
  return databaseLocationIn(privateFolder.path);
}
