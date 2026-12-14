import 'package:drift/drift.dart';

part 'app_database.g.dart';

/// Versão atual do esquema. Suba a cada mudança no esquema e escreva a
/// migração correspondente em [AppDatabase.migration]
/// (docs/arquitetura/04-banco-de-dados.md, seção 4.7).
const currentSchemaVersion = 2;

/// O banco do Alicerce. As tabelas vêm de `schema.drift`, gerado a partir de
/// `docs/banco/schema.sql` (ver `tool/reference_files.dart`).
///
/// Abra com `openEncryptedDatabase` e passe o resultado para o construtor.
@DriftDatabase(include: {'schema.drift'})
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => currentSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) => migrator.createAll(),
    onUpgrade: (migrator, from, to) async {
      if (from < 2) await _addPaymentMethodAndPerson(migrator);
    },
  );

  /// Versão 2 (ADR 0010): forma de pagamento e titular no lançamento.
  Future<void> _addPaymentMethodAndPerson(Migrator migrator) async {
    await migrator.addColumn(transactions, transactions.paymentMethod);
    await migrator.addColumn(transactions, transactions.personId);
  }
}
