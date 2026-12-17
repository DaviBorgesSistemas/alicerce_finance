import 'dart:io';

/// Onde um banco da família vive: um arquivo no computador e no celular, um
/// banco do navegador na web. O app só fala com esta interface.
abstract interface class DatabaseLocation {
  /// Se já existe um banco neste lugar.
  Future<bool> exists();

  /// Apaga o banco, se existir.
  Future<void> delete();

  /// Outro banco ao lado deste (os dados de exemplo ficam ao lado dos reais).
  DatabaseLocation sibling(String name);
}

/// O banco num arquivo (Windows, Android e iOS).
final class FileDatabaseLocation implements DatabaseLocation {
  const FileDatabaseLocation(this.file);

  final File file;

  @override
  Future<bool> exists() => file.exists();

  @override
  Future<void> delete() async {
    if (await file.exists()) await file.delete();
  }

  @override
  DatabaseLocation sibling(String name) => FileDatabaseLocation(
    File('${file.parent.path}${Platform.pathSeparator}$name'),
  );
}

/// Onde o banco fica no Windows: `%APPDATA%\Alicerce\alicerce.db`, a pasta de
/// dados do usuário (docs/arquitetura/04-banco-de-dados.md, 4.1). O app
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

/// Onde fica a cópia do banco feita antes de migrar da [fromVersion]:
/// `alicerce.db.bak-v1`. A cópia continua criptografada com a mesma senha.
File backupFileBeforeMigration(File file, int fromVersion) =>
    File('${file.path}.bak-v$fromVersion');
