import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../sync/synced_writer.dart';
import 'household_rows.dart';

/// [AccountRepository] sobre a tabela `accounts`.
final class DriftAccountRepository implements AccountRepository {
  DriftAccountRepository({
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
         table: database.accounts,
         householdId: householdId,
       );

  final AppDatabase _database;
  final SyncedWriter _writer;
  final String _householdId;
  final IdGenerator _ids;
  final DateTime Function() _now;
  final HouseholdRows<Accounts, AccountRow> _rows;

  /// Os ids são UUID v7, em ordem de criação: ordenar por id é ordenar pela
  /// ordem do cadastro.
  @override
  Stream<List<Account>> watchAll() {
    final query = _database.select(_database.accounts)
      ..where((_) => _rows.isVisible())
      ..orderBy([(account) => OrderingTerm(expression: account.id)]);
    return query.watch().map(
      (rows) => [for (final row in rows) _toAccount(row)],
    );
  }

  @override
  Future<String> create(AccountDraft draft) async {
    _checkIsValid(draft);
    final id = _ids.newId();
    await _writer.insert(
      _database.accounts,
      _editableColumns(draft).copyWith(
        id: Value(id),
        householdId: Value(_householdId),
        balanceUpdatedAt: Value(formatInstant(_now())),
        // Os instantes são preenchidos pelo SyncedWriter.
        createdAt: const Value(''),
        updatedAt: const Value(''),
      ),
    );
    return id;
  }

  @override
  Future<void> update(String id, AccountDraft draft) {
    _checkIsValid(draft);
    return _database.transaction(() async {
      final current = await _rows.findVisible(id);
      final hasBalanceChanged = current.balanceCents != draft.balance.cents;
      await _writer.update(
        _database.accounts,
        id,
        _editableColumns(draft).copyWith(
          balanceUpdatedAt: hasBalanceChanged
              ? Value(formatInstant(_now()))
              : const Value.absent(),
        ),
      );
    });
  }

  @override
  Future<void> updateBalance(String id, Money balance) =>
      _database.transaction(() async {
        await _rows.findVisible(id);
        await _writer.update(
          _database.accounts,
          id,
          AccountsCompanion(
            balanceCents: Value(balance.cents),
            balanceUpdatedAt: Value(formatInstant(_now())),
          ),
        );
      });

  @override
  Future<void> delete(String id) => _rows.softDelete(id);

  @override
  Future<void> restore(String id) => _rows.restore(id);

  static AccountsCompanion _editableColumns(AccountDraft draft) =>
      AccountsCompanion(
        institution: Value(draft.institution),
        name: Value(draft.nickname),
        ownerPersonId: Value(draft.ownerPersonId),
        type: Value(_codeOf(draft.type)),
        color: Value(draft.colorHex),
        initials: Value(draft.initials),
        balanceCents: Value(draft.balance.cents),
      );

  static void _checkIsValid(AccountDraft draft) {
    final problems = draft.problems();
    if (problems.isNotEmpty) throw ArgumentError(problems.values.join(' '));
  }

  static Account _toAccount(AccountRow row) => Account(
    id: row.id,
    institution: row.institution,
    nickname: row.name,
    ownerPersonId: row.ownerPersonId,
    type: _typeOf(row.type),
    colorHex: row.color,
    initials: row.initials ?? '',
    balance: Money.fromCents(row.balanceCents),
    balanceUpdatedAt: switch (row.balanceUpdatedAt) {
      final instant? => parseInstant(instant),
      null => null,
    },
  );

  /// Códigos da coluna `accounts.type` (`docs/banco/schema.sql`).
  static String _codeOf(AccountType type) => switch (type) {
    AccountType.checking => 'corrente',
    AccountType.savings => 'poupanca',
    AccountType.investment => 'investimento',
    AccountType.wallet => 'carteira',
    AccountType.other => 'outra',
  };

  static AccountType _typeOf(String code) => switch (code) {
    'corrente' => AccountType.checking,
    'poupanca' => AccountType.savings,
    'investimento' => AccountType.investment,
    'carteira' => AccountType.wallet,
    _ => AccountType.other,
  };
}
