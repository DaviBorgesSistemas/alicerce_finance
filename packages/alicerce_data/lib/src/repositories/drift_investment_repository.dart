import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../sync/synced_writer.dart';
import 'household_rows.dart';
import 'transaction_references.dart';

/// [InvestmentRepository] sobre as tabelas `investments` e
/// `investment_balances`.
final class DriftInvestmentRepository implements InvestmentRepository {
  DriftInvestmentRepository({
    required AppDatabase database,
    required SyncedWriter writer,
    required String householdId,
    IdGenerator ids = const UuidV7Generator(),
    DateTime Function() now = DateTime.now,
  }) : _database = database,
       _writer = writer,
       _householdId = householdId,
       _ids = ids,
       _now = now,
       _rows = HouseholdRows(
         database: database,
         writer: writer,
         table: database.investments,
         householdId: householdId,
       ),
       _references = TransactionReferences(
         database: database,
         householdId: householdId,
       );

  final AppDatabase _database;
  final SyncedWriter _writer;
  final String _householdId;
  final IdGenerator _ids;
  final DateTime Function() _now;
  final HouseholdRows<Investments, InvestmentRow> _rows;
  final TransactionReferences _references;

  /// Os ids são UUID v7, em ordem de criação: ordenar por id é ordenar pela
  /// ordem do cadastro.
  @override
  Stream<List<Investment>> watchAll() {
    final query = _database.select(_database.investments)
      ..where((_) => _rows.isVisible())
      ..orderBy([(investment) => OrderingTerm(expression: investment.id)]);
    return query.watch().map(
      (rows) => [for (final row in rows) _toInvestment(row)],
    );
  }

  @override
  Stream<List<InvestmentBalance>> watchBalanceHistory() {
    final balances = _database.investmentBalances;
    final investments = _database.investments;
    final query =
        _database.select(balances).join([
            innerJoin(
              investments,
              investments.id.equalsExp(balances.investmentId),
            ),
          ])
          ..where(
            balances.householdId.equals(_householdId) &
                balances.deletedAt.isNull() &
                investments.deletedAt.isNull(),
          )
          ..orderBy([OrderingTerm(expression: balances.date)]);
    return query.watch().map(
      (rows) => [for (final row in rows) _toBalance(row.readTable(balances))],
    );
  }

  @override
  Future<String> create(InvestmentDraft draft) async {
    _checkIsValid(draft);
    final id = _ids.newId();
    await _database.transaction(() async {
      await _references.checkAccountExists(draft.accountId!);
      await _writer.insert(
        _database.investments,
        _editableColumns(draft).copyWith(
          id: Value(id),
          householdId: Value(_householdId),
          balanceUpdatedAt: Value(formatInstant(_now())),
          // Os instantes são preenchidos pelo SyncedWriter.
          createdAt: const Value(''),
          updatedAt: const Value(''),
        ),
      );
      await _recordBalance(id, draft.balance);
    });
    return id;
  }

  @override
  Future<void> update(String id, InvestmentDraft draft) {
    _checkIsValid(draft);
    return _database.transaction(() async {
      final current = await _rows.findVisible(id);
      await _references.checkAccountExists(draft.accountId!);
      final hasBalanceChanged = current.balanceCents != draft.balance.cents;
      await _writer.update(
        _database.investments,
        id,
        _editableColumns(draft).copyWith(
          balanceUpdatedAt: hasBalanceChanged
              ? Value(formatInstant(_now()))
              : const Value.absent(),
        ),
      );
      if (hasBalanceChanged) await _recordBalance(id, draft.balance);
    });
  }

  @override
  Future<void> changeGoal(String id, InvestmentGoal goal) =>
      _database.transaction(() async {
        await _rows.findVisible(id);
        await _writer.update(
          _database.investments,
          id,
          InvestmentsCompanion(goal: Value(goal.code)),
        );
      });

  @override
  Future<void> registerMovement(String id, InvestmentMovement movement) =>
      _database.transaction(() async {
        final current = await _rows.findVisible(id);
        final problem = movement.problem(Money.fromCents(current.balanceCents));
        if (problem != null) throw ArgumentError(problem);

        final newBalance = movement.balanceAfter(
          Money.fromCents(current.balanceCents),
        );
        await _writer.update(
          _database.investments,
          id,
          InvestmentsCompanion(
            balanceCents: Value(newBalance.cents),
            balanceUpdatedAt: Value(formatInstant(_now())),
          ),
        );
        await _recordBalance(id, newBalance);
        if (movement.registersTransaction) {
          await _recordInLedger(current.product, movement);
        }
      });

  @override
  Future<void> delete(String id) => _rows.softDelete(id);

  @override
  Future<void> restore(String id) => _rows.restore(id);

  /// Grava o saldo de hoje no histórico; se já havia um ponto de hoje, ele
  /// passa a valer o saldo novo.
  Future<void> _recordBalance(String investmentId, Money balance) async {
    final balances = _database.investmentBalances;
    final today = toStoredDate(_now());
    final todaysPoint =
        await (_database.select(balances)..where(
              (point) =>
                  point.investmentId.equals(investmentId) &
                  point.date.equals(today) &
                  point.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    if (todaysPoint != null) {
      await _writer.update(
        balances,
        todaysPoint.id,
        InvestmentBalancesCompanion(balanceCents: Value(balance.cents)),
      );
      return;
    }
    await _writer.insert(
      balances,
      InvestmentBalancesCompanion(
        id: Value(_ids.newId()),
        householdId: Value(_householdId),
        investmentId: Value(investmentId),
        date: Value(today),
        balanceCents: Value(balance.cents),
        // Os instantes são preenchidos pelo SyncedWriter.
        createdAt: const Value(''),
        updatedAt: const Value(''),
      ),
    );
  }

  /// O lançamento do aporte (saída) ou do resgate (entrada) na conta.
  Future<void> _recordInLedger(
    String product,
    InvestmentMovement movement,
  ) async {
    final accountId = movement.ledgerAccountId!;
    await _references.checkAccountExists(accountId);
    final isContribution = movement.kind == MovementKind.contribution;
    final categoryId = isContribution
        ? await _references.investmentContributionCategoryId()
        : await _references.investmentWithdrawalCategoryId();
    await _writer.insert(
      _database.transactions,
      TransactionsCompanion(
        id: Value(_ids.newId()),
        householdId: Value(_householdId),
        date: Value(toStoredDate(movement.date)),
        amountCents: Value(
          isContribution ? -movement.amount.cents : movement.amount.cents,
        ),
        categoryId: Value(categoryId),
        description: Value(
          isContribution ? 'Aplicação · $product' : 'Resgate · $product',
        ),
        accountId: Value(accountId),
        // Os instantes são preenchidos pelo SyncedWriter.
        createdAt: const Value(''),
        updatedAt: const Value(''),
      ),
    );
  }

  static InvestmentsCompanion _editableColumns(InvestmentDraft draft) =>
      InvestmentsCompanion(
        accountId: Value(draft.accountId!),
        product: Value(draft.product),
        assetClass: Value(draft.assetClass.label),
        category: Value(draft.category.label),
        liquidity: Value(draft.liquidity.label),
        goal: Value(draft.goal.code),
        balanceCents: Value(draft.balance.cents),
      );

  static void _checkIsValid(InvestmentDraft draft) {
    final problems = draft.problems();
    if (problems.isNotEmpty) throw ArgumentError(problems.values.join(' '));
  }

  static Investment _toInvestment(InvestmentRow row) => Investment(
    id: row.id,
    accountId: row.accountId,
    product: row.product,
    assetClass: AssetClass.fromLabel(row.assetClass),
    category: AssetCategory.fromLabel(row.category),
    liquidity: Liquidity.fromLabel(row.liquidity),
    goal: InvestmentGoal.fromCode(row.goal),
    balance: Money.fromCents(row.balanceCents),
    balanceUpdatedAt: parseInstant(row.balanceUpdatedAt),
  );

  static InvestmentBalance _toBalance(InvestmentBalanceRow row) =>
      InvestmentBalance(
        investmentId: row.investmentId,
        date: parseStoredDate(row.date),
        balance: Money.fromCents(row.balanceCents),
      );
}
