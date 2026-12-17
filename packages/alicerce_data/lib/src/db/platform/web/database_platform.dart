import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';
import 'package:sqlite3/wasm.dart';

import '../../database_location.dart';
import '../../encrypted_database.dart';

/// Endereço do SQLite3 Multiple Ciphers compilado para WebAssembly, ao lado do
/// `index.html` (ADR 0017).
const _cipherWasmUrl = 'sqlite3mc.wasm';

/// Nome do arquivo dentro do sistema de arquivos virtual do navegador.
const _fileInsideBrowserDatabase = '/alicerce.db';

/// O SQLite3 Multiple Ciphers só cifra por um VFS seu, que embrulha o do
/// navegador e tem este prefixo no nome. Sem ele, `PRAGMA key` falha com
/// "Encryption is not supported by the VFS".
const _cipherVfsPrefix = 'multipleciphers-';

const _familyDatabaseName = 'alicerce';

/// As conexões abertas com o IndexedDB, por nome. O IndexedDB não apaga um
/// banco enquanto houver conexão aberta, e o drift não fecha a do sistema de
/// arquivos junto com o banco: quem reabre ou apaga fecha a anterior.
final _openFileSystems = <String, IndexedDbFileSystem>{};

Future<void> _closeFileSystemOf(String name) async {
  final previous = _openFileSystems.remove(name);
  await previous?.close();
}

Future<IndexedDbFileSystem> _openFileSystem(String name) async {
  await _closeFileSystemOf(name);
  final fileSystem = await IndexedDbFileSystem.open(dbName: name);
  _openFileSystems[name] = fileSystem;
  return fileSystem;
}

/// O banco da família no navegador, num banco do IndexedDB.
DatabaseLocation defaultDatabaseLocation() =>
    const BrowserDatabaseLocation(_familyDatabaseName);

/// No navegador não há pasta: o argumento é ignorado.
DatabaseLocation databaseLocationIn(String folderPath) =>
    defaultDatabaseLocation();

/// O banco num banco do IndexedDB chamado [name].
final class BrowserDatabaseLocation implements DatabaseLocation {
  const BrowserDatabaseLocation(this.name);

  final String name;

  @override
  Future<bool> exists() async {
    final names = await IndexedDbFileSystem.databases();
    return names?.contains(name) ?? false;
  }

  @override
  Future<void> delete() async {
    await _closeFileSystemOf(name);
    await IndexedDbFileSystem.deleteDatabase(name);
  }

  @override
  DatabaseLocation sibling(String siblingName) =>
      BrowserDatabaseLocation(siblingName);
}

/// Abre (ou cria) o banco de [location] criptografado com [password].
///
/// Roda na thread da tela, sem worker, porque o worker do drift não deixa
/// informar a chave (ADR 0017). Se a senha não conferir, lança
/// [WrongPassword] aqui mesmo.
Future<QueryExecutor> openEncryptedDatabase(
  DatabaseLocation location,
  String password,
) async {
  if (password.isEmpty) throw ArgumentError.value(password, 'password');
  final browserLocation = _browserOf(location);
  final sqlite3 = await WasmSqlite3.loadFromUrl(Uri.parse(_cipherWasmUrl));
  final fileSystem = await _openFileSystem(browserLocation.name);
  sqlite3.registerVirtualFileSystem(fileSystem, makeDefault: true);

  final cipherSqlite3 = _CipherSqlite3(sqlite3, fileSystem);
  _openAndUnlock(cipherSqlite3, password).close();
  return WasmDatabase(
    sqlite3: cipherSqlite3,
    path: _fileInsideBrowserDatabase,
    fileSystem: fileSystem,
    setup: (database) => unlockDatabase(database, password),
  );
}

/// Troca a senha do banco aberto pelo drift. Confere antes a [currentPassword];
/// se não conferir, lança [WrongPassword] e nada muda.
Future<void> changeDatabasePassword(
  GeneratedDatabase database, {
  required DatabaseLocation location,
  required String currentPassword,
  required String newPassword,
}) async {
  _browserOf(location);
  final sqlite3 = await WasmSqlite3.loadFromUrl(Uri.parse(_cipherWasmUrl));
  final fileSystem = await _openFileSystem(_browserOf(location).name);
  sqlite3.registerVirtualFileSystem(fileSystem, makeDefault: true);
  _openAndUnlock(_CipherSqlite3(sqlite3, fileSystem), currentPassword).close();
  await rekeyDatabase(database, newPassword);
}

BrowserDatabaseLocation _browserOf(DatabaseLocation location) {
  if (location is BrowserDatabaseLocation) return location;
  throw ArgumentError.value(
    location,
    'location',
    'não é um banco do navegador',
  );
}

CommonDatabase _openAndUnlock(CommonSqlite3 sqlite3, String password) {
  final database = sqlite3.open(_fileInsideBrowserDatabase);
  try {
    unlockDatabase(database, password);
    return database;
  } on Object {
    database.close();
    rethrow;
  }
}

/// O SQLite do navegador que abre todo arquivo pelo VFS cifrado. O drift abre
/// o banco por `open(caminho)`, sem deixar escolher o VFS; este embrulho
/// escolhe por ele.
final class _CipherSqlite3 implements CommonSqlite3 {
  _CipherSqlite3(this._inner, VirtualFileSystem fileSystem)
    : _cipherVfsName = '$_cipherVfsPrefix${fileSystem.name}';

  final CommonSqlite3 _inner;
  final String _cipherVfsName;

  @override
  CommonDatabase open(
    String filename, {
    String? vfs,
    OpenMode mode = OpenMode.readWriteCreate,
    bool uri = false,
    bool? mutex,
  }) => _inner.open(
    filename,
    vfs: vfs ?? _cipherVfsName,
    mode: mode,
    uri: uri,
    mutex: mutex,
  );

  @override
  CommonDatabase openInMemory({String? vfs}) => _inner.openInMemory(vfs: vfs);

  @override
  Version get version => _inner.version;

  @override
  String? get tempDirectory => _inner.tempDirectory;

  @override
  set tempDirectory(String? value) => _inner.tempDirectory = value;

  @override
  void registerVirtualFileSystem(
    VirtualFileSystem vfs, {
    bool makeDefault = false,
  }) => _inner.registerVirtualFileSystem(vfs, makeDefault: makeDefault);

  @override
  void unregisterVirtualFileSystem(VirtualFileSystem vfs) =>
      _inner.unregisterVirtualFileSystem(vfs);
}
