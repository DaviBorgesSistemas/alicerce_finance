import 'package:drift/drift.dart';

part 'app_database.g.dart';

/// Versão atual do esquema. Suba a cada mudança no esquema e escreva a
/// migração correspondente em [AppDatabase.migration]
/// (docs/arquitetura/04-banco-de-dados.md, seção 4.7).
const currentSchemaVersion = 6;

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
      if (from < 3) await _addDebtDueDayAndNetWorthSnapshots(migrator);
      if (from < 4) await _addSubcategoryBudgetsAndGroupColors(migrator);
      if (from < 5) await _addMonthlyGoalShares(migrator);
      if (from < 6) await migrator.addColumn(cards, cards.variant);
    },
  );

  /// Versão 2 (ADR 0010): forma de pagamento e titular no lançamento.
  Future<void> _addPaymentMethodAndPerson(Migrator migrator) async {
    await migrator.addColumn(transactions, transactions.paymentMethod);
    await migrator.addColumn(transactions, transactions.personId);
  }

  /// Versão 3: dia da parcela nas dívidas (para a Agenda) e a fotografia
  /// mensal do patrimônio (para o gráfico de evolução).
  Future<void> _addDebtDueDayAndNetWorthSnapshots(Migrator migrator) async {
    await migrator.addColumn(debts, debts.dueDay);
    await migrator.createTable(netWorthSnapshots);
    await migrator.createIndex(netWorthSnapshotsUq);
  }

  /// Versão 4 (ADR 0013): metas por subcategoria e as cores padrão das
  /// classificações que passam no validador de daltonismo.
  Future<void> _addSubcategoryBudgetsAndGroupColors(Migrator migrator) async {
    await migrator.createTable(subcategoryBudgetEntries);
    await migrator.createIndex(subcategoryBudgetEntriesUq);
    await _replaceLegacyDefaultGroupColors();
  }

  /// Versão 5 (INV-07): a divisão da meta de investimento mensal entre os
  /// objetivos da carteira.
  Future<void> _addMonthlyGoalShares(Migrator migrator) async {
    await migrator.createTable(monthlyGoalShares);
    await migrator.createIndex(monthlyGoalSharesUq);
  }

  /// Troca a cor só de quem ainda tem a cor padrão antiga: a tela de
  /// Categorias não existia, mas um backup restaurado pode ter outra cor.
  Future<void> _replaceLegacyDefaultGroupColors() async {
    for (final change in legacyDefaultGroupColors) {
      await customStatement(
        'UPDATE category_groups SET color = ? WHERE code = ? AND color = ?',
        [change.newColor, change.groupCode, change.oldColor],
      );
    }
  }
}

/// Cores padrão das classificações até o esquema 3, e as que as substituem.
///
/// As antigas (do protótipo) reprovavam no validador de daltonismo; as novas
/// são a paleta categórica da skill `dataviz`, na ordem em que as
/// classificações aparecem empilhadas no gráfico do Plano.
const legacyDefaultGroupColors = [
  (groupCode: 'obrig', oldColor: '#1f6150', newColor: '#257de0'),
  (groupCode: 'naoobrig', oldColor: '#e2833a', newColor: '#f47230'),
  (groupCode: 'dizimo', oldColor: '#9a7b5a', newColor: '#00b894'),
  (groupCode: 'empresa', oldColor: '#5b63c9', newColor: '#f2a600'),
  (groupCode: 'financ', oldColor: '#e2ad16', newColor: '#ee7fac'),
  (groupCode: 'dividas', oldColor: '#c2577a', newColor: '#008a17'),
  (groupCode: 'projetos', oldColor: '#5aa469', newColor: '#6a4ce2'),
  (groupCode: 'invest', oldColor: '#2a9d8f', newColor: '#ec4647'),
];
