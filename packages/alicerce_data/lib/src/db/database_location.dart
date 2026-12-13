import 'dart:io';

/// Onde o banco fica: `%APPDATA%\Alicerce\alicerce.db`, a pasta de dados do
/// usuário no Windows (docs/arquitetura/04-banco-de-dados.md, 4.1). O app
/// nunca grava na pasta de instalação.
File defaultDatabaseFile() {
  final appData = Platform.environment['APPDATA'];
  if (appData == null || appData.isEmpty) {
    throw StateError('Variável APPDATA ausente: não há onde guardar o banco.');
  }
  return File(
    '$appData${Platform.pathSeparator}Alicerce'
    '${Platform.pathSeparator}alicerce.db',
  );
}
