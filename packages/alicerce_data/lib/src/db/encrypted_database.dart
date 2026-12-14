import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart';

import 'app_database.dart';

/// Código de resultado do SQLite para "o arquivo não é um banco de dados".
/// Com o SQLCipher, é o que aparece quando a senha não confere.
const _sqliteNotADatabase = 26;

/// Motivo pelo qual o banco criptografado não pôde ser aberto.
sealed class OpenDatabaseFailure implements Exception {
  const OpenDatabaseFailure();

  /// Texto pronto para mostrar ao usuário.
  String get message;

  @override
  String toString() => message;
}

/// A senha informada não abre o arquivo.
final class WrongPassword extends OpenDatabaseFailure {
  const WrongPassword();

  @override
  String get message => 'A senha não confere.';
}

/// O SQLite carregado não tem criptografia. Acontece se o app for compilado
/// sem a opção `source: sqlcipher` do pacote sqlite3 (pubspec.yaml da raiz).
final class EncryptionUnavailable extends OpenDatabaseFailure {
  const EncryptionUnavailable();

  @override
  String get message =>
      'Esta versão do Alicerce foi gerada sem criptografia e não pode abrir o banco.';
}

/// Abre (ou cria) o banco em [file] criptografado com [password], para o drift.
///
/// A senha é conferida antes de entregar o banco: se não conferir, lança
/// [WrongPassword] aqui mesmo, e não na primeira consulta.
///
/// Se o banco estiver numa versão antiga do esquema, guarda antes uma cópia
/// do arquivo ([backupFileBeforeMigration]): o drift migra na primeira
/// consulta, e a cópia permite voltar se a migração der errado.
Future<QueryExecutor> openEncryptedDatabase(File file, String password) async {
  _checkPasswordIsNotEmpty(password);
  if (file.existsSync()) {
    final existing = _openAndUnlock(file, password);
    final storedVersion = existing.userVersion;
    existing.close();
    _copyIfMigrationIsNeeded(file, storedVersion);
  } else {
    file.parent.createSync(recursive: true);
  }
  return NativeDatabase.createInBackground(
    file,
    setup: (database) => unlockDatabase(database, password),
  );
}

/// Destrava um banco recém-aberto: confere se há criptografia, aplica a
/// senha, confere se ela abre o arquivo e liga as chaves estrangeiras.
///
/// Deve ser a primeira coisa feita na conexão.
void unlockDatabase(Database database, String password) {
  _checkPasswordIsNotEmpty(password);
  _checkEncryptionIsAvailable(database);
  database.execute('PRAGMA key = ${_quoteSqlString(password)};');
  _checkPasswordOpensFile(database);
  database.execute('PRAGMA foreign_keys = ON;');
}

/// Troca a senha de um banco já destravado. Recifra o arquivo inteiro.
void changePassword(Database database, String newPassword) {
  _checkPasswordIsNotEmpty(newPassword);
  database.execute('PRAGMA rekey = ${_quoteSqlString(newPassword)};');
}

/// Troca a senha do banco aberto pelo drift. Confere antes a [currentPassword]
/// numa conexão separada; se não conferir, lança [WrongPassword] e nada muda.
Future<void> changeDatabasePassword(
  GeneratedDatabase database, {
  required File file,
  required String currentPassword,
  required String newPassword,
}) async {
  _checkPasswordIsNotEmpty(newPassword);
  _openAndUnlock(file, currentPassword).close();
  await database.customStatement(
    'PRAGMA rekey = ${_quoteSqlString(newPassword)};',
  );
}

/// Onde fica a cópia do banco feita antes de migrar da [fromVersion]:
/// `alicerce.db.bak-v1`. A cópia continua criptografada com a mesma senha.
File backupFileBeforeMigration(File file, int fromVersion) =>
    File('${file.path}.bak-v$fromVersion');

/// Versão 0 é um arquivo novo, ainda sem tabelas: não há o que guardar.
void _copyIfMigrationIsNeeded(File file, int storedVersion) {
  final isOlderSchema =
      storedVersion > 0 && storedVersion < currentSchemaVersion;
  if (!isOlderSchema) return;
  file.copySync(backupFileBeforeMigration(file, storedVersion).path);
}

Database _openAndUnlock(File file, String password) {
  final database = sqlite3.open(file.path);
  try {
    unlockDatabase(database, password);
    return database;
  } on Object {
    database.close();
    rethrow;
  }
}

/// Senha vazia faria o SQLCipher gravar o arquivo sem criptografia.
void _checkPasswordIsNotEmpty(String password) {
  if (password.isEmpty) {
    throw ArgumentError.value(password, 'password', 'não pode ser vazia');
  }
}

void _checkEncryptionIsAvailable(Database database) {
  final cipherVersion = database.select('PRAGMA cipher_version;');
  if (cipherVersion.isEmpty) throw const EncryptionUnavailable();
}

/// O SQLCipher só lê o arquivo na primeira consulta; é ali que a senha
/// errada aparece.
void _checkPasswordOpensFile(Database database) {
  try {
    database.select('SELECT count(*) FROM sqlite_master;');
  } on SqliteException catch (error) {
    if (error.resultCode == _sqliteNotADatabase) throw const WrongPassword();
    rethrow;
  }
}

/// PRAGMA não aceita parâmetros vinculados; a senha vira um literal SQL
/// com as aspas simples dobradas.
String _quoteSqlString(String value) => "'${value.replaceAll("'", "''")}'";
