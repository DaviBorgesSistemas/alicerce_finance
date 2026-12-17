import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../app_database.dart';
import '../../database_location.dart';
import '../../encrypted_database.dart';

/// O banco da família no Windows, em `%APPDATA%\Alicerce`.
DatabaseLocation defaultDatabaseLocation() =>
    FileDatabaseLocation(defaultDatabaseFile());

/// O banco da família numa [folderPath] (a pasta privada do app no celular).
DatabaseLocation databaseLocationIn(String folderPath) => FileDatabaseLocation(
  File('$folderPath${Platform.pathSeparator}alicerce.db'),
);

/// Abre (ou cria) o banco em [location] criptografado com [password], para o
/// drift.
///
/// A senha é conferida antes de entregar o banco: se não conferir, lança
/// [WrongPassword] aqui mesmo, e não na primeira consulta.
///
/// Se o banco estiver numa versão antiga do esquema, guarda antes uma cópia
/// do arquivo ([backupFileBeforeMigration]): o drift migra na primeira
/// consulta, e a cópia permite voltar se a migração der errado.
Future<QueryExecutor> openEncryptedDatabase(
  DatabaseLocation location,
  String password,
) async {
  final file = _fileOf(location);
  if (password.isEmpty) throw ArgumentError.value(password, 'password');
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

/// Troca a senha do banco aberto pelo drift. Confere antes a [currentPassword]
/// numa conexão separada; se não conferir, lança [WrongPassword] e nada muda.
Future<void> changeDatabasePassword(
  GeneratedDatabase database, {
  required DatabaseLocation location,
  required String currentPassword,
  required String newPassword,
}) async {
  _openAndUnlock(_fileOf(location), currentPassword).close();
  await rekeyDatabase(database, newPassword);
}

File _fileOf(DatabaseLocation location) {
  if (location is FileDatabaseLocation) return location.file;
  throw ArgumentError.value(location, 'location', 'não é um arquivo');
}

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
