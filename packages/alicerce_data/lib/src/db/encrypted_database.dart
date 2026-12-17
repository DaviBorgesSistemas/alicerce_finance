import 'package:drift/drift.dart';
import 'package:sqlite3/common.dart';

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

/// Destrava um banco recém-aberto: confere se há criptografia, aplica a
/// senha, confere se ela abre o arquivo e liga as chaves estrangeiras.
///
/// Deve ser a primeira coisa feita na conexão.
void unlockDatabase(CommonDatabase database, String password) {
  _checkPasswordIsNotEmpty(password);
  _checkEncryptionIsAvailable(database);
  database.execute('PRAGMA key = ${_quoteSqlString(password)};');
  _checkPasswordOpensFile(database);
  database.execute('PRAGMA foreign_keys = ON;');
}

/// Troca a senha de um banco já destravado. Recifra o arquivo inteiro.
void changePassword(CommonDatabase database, String newPassword) {
  _checkPasswordIsNotEmpty(newPassword);
  database.execute('PRAGMA rekey = ${_quoteSqlString(newPassword)};');
}

/// Troca a senha do banco aberto pelo drift. Quem chama confere antes a senha
/// atual (cada plataforma abre o arquivo de um jeito).
Future<void> rekeyDatabase(
  GeneratedDatabase database,
  String newPassword,
) async {
  _checkPasswordIsNotEmpty(newPassword);
  await database.customStatement(
    'PRAGMA rekey = ${_quoteSqlString(newPassword)};',
  );
}

/// Senha vazia faria o SQLCipher gravar o arquivo sem criptografia.
void _checkPasswordIsNotEmpty(String password) {
  if (password.isEmpty) {
    throw ArgumentError.value(password, 'password', 'não pode ser vazia');
  }
}

void _checkEncryptionIsAvailable(CommonDatabase database) {
  // SQLCipher responde ao `cipher_version`; o SQLite3 Multiple Ciphers (web)
  // responde ao `cipher`. O SQLite comum não responde a nenhum dos dois.
  final hasEncryption =
      database.select('PRAGMA cipher_version;').isNotEmpty ||
      database.select('PRAGMA cipher;').isNotEmpty;
  if (!hasEncryption) throw const EncryptionUnavailable();
}

/// O SQLCipher só lê o arquivo na primeira consulta; é ali que a senha
/// errada aparece.
void _checkPasswordOpensFile(CommonDatabase database) {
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
