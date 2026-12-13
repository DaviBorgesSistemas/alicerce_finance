import 'package:sqlite3/sqlite3.dart';

/// Mostra as versões do SQLite e do SQLCipher carregadas pelo pacote sqlite3.
void main() {
  final database = sqlite3.open(':memory:');
  final cipher = database.select('PRAGMA cipher_version;');
  print('SQLite ${sqlite3.version.libVersion}');
  print('SQLCipher ${cipher.isEmpty ? 'ausente' : cipher.first.values.first}');
  database.close();
}
