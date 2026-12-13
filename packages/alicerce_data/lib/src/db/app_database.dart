import 'package:drift/drift.dart';

part 'app_database.g.dart';

/// O banco do Alicerce. As tabelas vêm de `schema.drift`, gerado a partir de
/// `docs/banco/schema.sql` (ver `tool/reference_files.dart`).
///
/// Abra com `openEncryptedDatabase` e passe o resultado para o construtor.
@DriftDatabase(include: {'schema.drift'})
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Suba a cada mudança no esquema e escreva a migração correspondente
  /// (docs/arquitetura/04-banco-de-dados.md, seção 4.7).
  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration =>
      MigrationStrategy(onCreate: (migrator) => migrator.createAll());
}
