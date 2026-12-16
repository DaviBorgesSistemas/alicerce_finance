import 'dart:io';

import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';

/// Mede as consultas das telas principais com ~36 mil lançamentos (10 anos de
/// uma família ativa; docs/arquitetura/01-visao-geral.md, requisito de
/// desempenho). Rode com `dart run tool/performance_benchmark.dart`.
///
/// O limite de cada tela é 1 s (`budgetMilliseconds`); a saída marca as que
/// passam do limite.
const transactionCount = 36000;
const budgetMilliseconds = 1000;

Future<void> main() async {
  final database = AppDatabase(NativeDatabase.memory());
  final writer = await SyncedWriter.open(database);
  final householdId = await createFamily(
    database: database,
    writer: writer,
    ids: const UuidV7Generator(),
    draft: FamilyDraft(householdName: 'Família', holders: ['Ana', 'Davi']),
  );
  await _seed(database, householdId);

  final transactions = DriftTransactionRepository(
    database: database,
    writer: writer,
    householdId: householdId,
  );
  final reports = DriftReportRepository(
    database: database,
    householdId: householdId,
  );
  final budgets = DriftBudgetRepository(
    database: database,
    writer: writer,
    householdId: householdId,
  );
  final statements = DriftCardStatementRepository(
    database: database,
    writer: writer,
    householdId: householdId,
  );

  final catalog = DriftCategoryCatalogRepository(
    database: database,
    writer: writer,
    householdId: householdId,
  );
  final backup = DriftBackupRepository(
    database: database,
    writer: writer,
    householdId: householdId,
  );

  final last = Month(2026, 12);
  final first = Month(2017, 1);
  await _time(
    'Lançamentos: mês atual',
    () => transactions.watchMonth(last).first,
  );
  await _time(
    'Início: 5 mais recentes',
    () => transactions.watchRecent().first,
  );
  await _time(
    'Busca (Ctrl+K): termo comum',
    () => transactions.search('mercado'),
  );
  await _time(
    'Busca (Ctrl+K): termo raro',
    () => transactions.search('zzzraro'),
  );
  await _time(
    'Plano: gasto do mês',
    () => budgets.watchSpending(from: last, to: last).first,
  );
  await _time(
    'Plano: gasto de 12 meses',
    () => budgets.watchSpending(from: Month(2026, 1), to: last).first,
  );
  await _time(
    'Relatórios: 12 meses por categoria',
    () => reports.watchCategoryTotals(from: Month(2026, 1), to: last).first,
  );
  await _time(
    'Relatórios: 10 anos por categoria',
    () => reports.watchCategoryTotals(from: first, to: last).first,
  );
  await _time(
    'Relatórios: anos com lançamentos',
    () => reports.watchYearsWithTransactions().first,
  );
  await _time(
    'Relatórios: por tag (12 meses)',
    () => reports.watchTagTotals(from: Month(2026, 1), to: last).first,
  );
  await _time(
    'Contas: totais das faturas',
    () => statements.watchTotals().first,
  );
  await _time(
    'Contas: fatura do cartão',
    () => statements.watchStatement(_cardId, last).first,
  );

  await _time(
    'Categorias: uso de cada categoria',
    () => catalog.watchUsage().first,
  );
  await _time('Backup: exportar tudo', () => backup.export());
  await _time(
    'Exportar lançamentos (CSV)',
    () => backup.exportTransactionsCsv(),
  );

  await database.close();
  exit(0);
}

late String _cardId;

Future<void> _time(String name, Future<Object?> Function() run) async {
  final stopwatch = Stopwatch()..start();
  await run();
  stopwatch.stop();
  final milliseconds = stopwatch.elapsedMilliseconds;
  final flag = milliseconds > budgetMilliseconds ? '  <-- LENTO' : '';
  print('${milliseconds.toString().padLeft(6)} ms  $name$flag');
}

/// Grava os lançamentos direto em SQL, sem passar pelo repositório (que
/// grava um por vez na fila de sincronização): só a leitura é medida.
Future<void> _seed(AppDatabase database, String householdId) async {
  const now = '2026-12-16T12:00:00.000Z';
  _cardId = 'card-1';
  await database.customStatement(
    "INSERT INTO accounts (id, household_id, institution, created_at, updated_at) "
    "VALUES ('acc-1', '$householdId', 'Banco', '$now', '$now')",
  );
  await database.customStatement(
    "INSERT INTO cards (id, household_id, name, last4, closing_day, due_day, limit_cents, created_at, updated_at) "
    "VALUES ('$_cardId', '$householdId', 'Cartão', '1234', 5, 12, 500000, '$now', '$now')",
  );
  final categoryIds = [
    for (final row
        in await database
            .customSelect(
              'SELECT id FROM categories WHERE household_id = ?1',
              variables: [Variable(householdId)],
            )
            .get())
      row.read<String>('id'),
  ];
  const merchants = [
    'Mercado',
    'Posto',
    'Farmácia',
    'Padaria',
    'Netflix',
    'iFood',
    'Escola',
    'Energia',
  ];

  await database.customStatement('PRAGMA foreign_keys = OFF');
  await database.batch((batch) {
    for (var index = 0; index < transactionCount; index++) {
      final month = index % 120;
      final date = DateTime.utc(
        2017 + month ~/ 12,
        1 + month % 12,
        1 + index % 28,
      );
      final dateText = date.toIso8601String().substring(0, 10);
      final isCard = index % 3 == 0;
      final isTransfer = index % 40 == 0;
      final hasCategory = index % 30 != 0;
      batch.customStatement(
        'INSERT INTO transactions (id, household_id, date, amount_cents, '
        'category_id, merchant, description, account_id, card_id, '
        'statement_month, transfer_id, created_at, updated_at) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          't$index',
          householdId,
          dateText,
          -(1000 + index * 7 % 50000),
          hasCategory ? categoryIds[index % categoryIds.length] : null,
          merchants[index % merchants.length],
          'Compra $index',
          isCard ? null : 'acc-1',
          isCard ? _cardId : null,
          isCard ? dateText.substring(0, 7) : null,
          isTransfer ? 'tr${index ~/ 2}' : null,
          now,
          now,
        ],
      );
    }
  });
  await database.customStatement('PRAGMA foreign_keys = ON');
}
