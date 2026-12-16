import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../sync/synced_writer.dart';
import 'household_rows.dart';
import 'transaction_columns.dart';
import 'tag_links.dart';
import 'transaction_references.dart';

/// [TransactionRepository] sobre as tabelas `transactions`, `tags` e
/// `transaction_tags`.
final class DriftTransactionRepository implements TransactionRepository {
  DriftTransactionRepository({
    required AppDatabase database,
    required SyncedWriter writer,
    required String householdId,
    IdGenerator ids = const UuidV7Generator(),
  }) : _database = database,
       _writer = writer,
       _householdId = householdId,
       _ids = ids,
       _rows = HouseholdRows(
         database: database,
         writer: writer,
         table: database.transactions,
         householdId: householdId,
       ),
       _references = TransactionReferences(
         database: database,
         householdId: householdId,
       ),
       _tags = TagLinks(
         database: database,
         writer: writer,
         householdId: householdId,
         ids: ids,
       );

  final AppDatabase _database;
  final SyncedWriter _writer;
  final String _householdId;
  final IdGenerator _ids;
  final HouseholdRows<Transactions, TransactionRow> _rows;
  final TransactionReferences _references;
  final TagLinks _tags;

  /// Um pagamento de fatura é um par ligado por `transfer_id` em que um dos
  /// lados é do cartão; a transferência entre contas só tem contas.
  static const _isStatementPaymentSql =
      't.transfer_id IS NOT NULL AND EXISTS ('
      '  SELECT 1 FROM transactions side'
      '  WHERE side.transfer_id = t.transfer_id AND side.card_id IS NOT NULL)';

  /// Uma consulta só, que já traz as tags de cada lançamento e usa o índice
  /// `transactions_household_date_idx`.
  @override
  Stream<List<Transaction>> watchMonth(Month month) => _selectWithTags(
    'AND t.date BETWEEN ?2 AND ?3 ORDER BY t.date, t.id',
    extraVariables: [
      Variable(toStoredDate(month.firstDay)),
      Variable(toStoredDate(month.lastDay)),
    ],
  ).watch().map(_toTransactions);

  /// Mesmo índice, lido de trás para a frente e parado no [limit].
  @override
  Stream<List<Transaction>> watchRecent({int limit = 5}) => _selectWithTags(
    'ORDER BY t.date DESC, t.id DESC LIMIT ?2',
    extraVariables: [Variable(limit)],
  ).watch().map(_toTransactions);

  /// O SQLite não ignora acentos ("cafe" não acha "Café"), então o texto é
  /// comparado no Dart. Para não montar um [Transaction] de cada linha da
  /// família, só os que casam são convertidos, e a leitura para ao completar
  /// o [limit] (as linhas vêm da mais recente para a mais antiga).
  ///
  /// A marca de pagamento de fatura (uma consulta por lançamento com
  /// transferência) só é calculada para os que casaram: com ~36 mil
  /// lançamentos, calculá-la para todos levava quase 3 s.
  @override
  Future<List<Transaction>> search(String text, {int limit = 8}) async {
    final searchKey = normalizeForSearch(text);
    if (searchKey.isEmpty) return const [];

    final rows = await _selectWithTags(
      'ORDER BY t.date DESC, t.id DESC',
      paymentFlagSql: '0',
    ).get();
    final matches = <QueryRow>[];
    for (final row in rows) {
      if (!_rowContains(row, searchKey)) continue;
      matches.add(row);
      if (matches.length == limit) break;
    }
    final paymentTransferIds = await _statementPaymentTransferIds(matches);
    return [
      for (final row in matches)
        toTransaction(
          _database.transactions.map(row.data),
          joinedTags: row.read<String?>('joined_tags'),
          isStatementPayment: paymentTransferIds.contains(
            row.read<String?>('transfer_id'),
          ),
        ),
    ];
  }

  /// Dos lançamentos de [rows], os `transfer_id` que são pagamento de fatura.
  Future<Set<String>> _statementPaymentTransferIds(List<QueryRow> rows) async {
    final transferIds = {
      for (final row in rows) ?row.read<String?>('transfer_id'),
    };
    if (transferIds.isEmpty) return {};
    final placeholders = List.filled(transferIds.length, '?').join(', ');
    final paymentRows = await _database
        .customSelect(
          'SELECT DISTINCT transfer_id FROM transactions '
          'WHERE card_id IS NOT NULL AND transfer_id IN ($placeholders)',
          variables: [for (final id in transferIds) Variable(id)],
          readsFrom: {_database.transactions},
        )
        .get();
    return {for (final row in paymentRows) row.read<String>('transfer_id')};
  }

  /// Lançamentos não excluídos da família, com as tags juntas e a marca de
  /// pagamento de fatura. [filterAndOrder] continua o `WHERE` (começando
  /// por `AND`) ou já traz o `ORDER BY`; suas variáveis começam em `?2`.
  ///
  /// [paymentFlagSql] é a expressão de `is_statement_payment`; quem não usa a
  /// marca passa `'0'` para evitar a subconsulta.
  Selectable<QueryRow> _selectWithTags(
    String filterAndOrder, {
    List<Variable> extraVariables = const [],
    String paymentFlagSql = _isStatementPaymentSql,
  }) => _database.customSelect(
    'SELECT t.*, ('
    '  SELECT group_concat(tag.name, char(31))'
    '  FROM transaction_tags link JOIN tags tag ON tag.id = link.tag_id'
    '  WHERE link.transaction_id = t.id'
    '    AND link.deleted_at IS NULL AND tag.deleted_at IS NULL'
    ') AS joined_tags, '
    '$paymentFlagSql AS is_statement_payment '
    'FROM transactions t '
    'WHERE t.household_id = ?1 AND t.deleted_at IS NULL '
    '$filterAndOrder',
    variables: [Variable(_householdId), ...extraVariables],
    readsFrom: {
      _database.transactions,
      _database.transactionTags,
      _database.tags,
    },
  );

  List<Transaction> _toTransactions(List<QueryRow> rows) => [
    for (final row in rows) _toTransaction(row),
  ];

  Transaction _toTransaction(QueryRow row) => toTransaction(
    _database.transactions.map(row.data),
    joinedTags: row.read<String?>('joined_tags'),
    isStatementPayment: row.read<bool>('is_statement_payment'),
  );

  static bool _rowContains(QueryRow row, String searchKey) {
    final searchable = [
      row.read<String>('merchant'),
      row.read<String>('description'),
      row.read<String?>('notes') ?? '',
      (row.read<String?>('joined_tags') ?? '').replaceAll(tagSeparator, ' '),
    ].join(' ');
    return normalizeForSearch(searchable).contains(searchKey);
  }

  @override
  Future<List<String>> create(TransactionDraft draft) async {
    _checkIsValid(draft.problems());
    return _database.transaction(() async {
      final billingDays = await _references.billingDaysOf(draft.means!);
      final planned = planTransactions(draft, billingDays: billingDays);
      final seriesId = planned.length > 1 ? _ids.newId() : null;
      final createdIds = <String>[];
      for (final entry in planned) {
        final id = _ids.newId();
        await _writer.insert(
          _database.transactions,
          editableColumns(draft).copyWith(
            id: Value(id),
            householdId: Value(_householdId),
            date: Value(toStoredDate(entry.date)),
            amountCents: Value(entry.amount.cents),
            statementMonth: Value(entry.statementMonth?.toString()),
            seriesId: Value(seriesId),
            installmentNumber: Value(entry.installmentNumber),
            installmentTotal: Value(entry.installmentTotal),
            // Os instantes são preenchidos pelo SyncedWriter.
            createdAt: const Value(''),
            updatedAt: const Value(''),
          ),
        );
        await _tags.link(id, draft.tags);
        createdIds.add(id);
      }
      return createdIds;
    });
  }

  /// O drift aninha as transações de cada [create] nesta, como pontos de
  /// salvamento: um erro em qualquer rascunho desfaz todos.
  @override
  Future<List<String>> createAll(List<TransactionDraft> drafts) async {
    for (final draft in drafts) {
      _checkIsValid(draft.problems());
    }
    return _database.transaction(() async {
      final createdIds = <String>[];
      for (final draft in drafts) {
        createdIds.addAll(await create(draft));
      }
      return createdIds;
    });
  }

  @override
  Future<void> update(String id, TransactionDraft draft) async {
    _checkIsValid(draft.problems());
    return _database.transaction(() async {
      final current = await _rows.findVisible(id);
      if (current.transferId != null) {
        throw StateError('Transferência: altere pelos dois lados juntos');
      }
      final billingDays = await _references.billingDaysOf(draft.means!);
      final date = draft.date!;
      await _writer.update(
        _database.transactions,
        id,
        editableColumns(draft).copyWith(
          date: Value(toStoredDate(date)),
          amountCents: Value(draft.signedAmount.cents),
          statementMonth: Value(_statementMonthOf(draft, billingDays)),
        ),
      );
      await _tags.replace(id, draft.tags);
    });
  }

  @override
  Future<String> createTransfer(TransferDraft draft) async {
    _checkIsValid(draft.problems());
    return _database.transaction(() async {
      await _references.checkAccountExists(draft.fromAccountId!);
      await _references.checkAccountExists(draft.toAccountId!);
      final transferId = _ids.newId();
      final categoryId = await _references.transferCategoryId();
      for (final side in _transferSides(draft)) {
        await _writer.insert(
          _database.transactions,
          side.copyWith(
            id: Value(_ids.newId()),
            householdId: Value(_householdId),
            categoryId: Value(categoryId),
            transferId: Value(transferId),
            createdAt: const Value(''),
            updatedAt: const Value(''),
          ),
        );
      }
      return transferId;
    });
  }

  @override
  Future<TransferDraft> findTransfer(String transferId) async {
    final (:outgoing, :incoming) = await _transferRows(transferId);
    _checkIsBetweenAccounts(outgoing, incoming);
    return TransferDraft(
      fromAccountId: outgoing.accountId,
      toAccountId: incoming.accountId,
      amount: Money.fromCents(incoming.amountCents),
      date: parseStoredDate(incoming.date),
      description: incoming.description,
    );
  }

  @override
  Future<void> updateTransfer(String transferId, TransferDraft draft) async {
    _checkIsValid(draft.problems());
    return _database.transaction(() async {
      await _references.checkAccountExists(draft.fromAccountId!);
      await _references.checkAccountExists(draft.toAccountId!);
      final (:outgoing, :incoming) = await _transferRows(transferId);
      _checkIsBetweenAccounts(outgoing, incoming);
      final [outgoingSide, incomingSide] = _transferSides(draft);
      await _writer.update(_database.transactions, outgoing.id, outgoingSide);
      await _writer.update(_database.transactions, incoming.id, incomingSide);
    });
  }

  @override
  Future<List<String>> delete(Iterable<String> ids) {
    final requested = ids.toSet();
    return _database.transaction(() async {
      final rows = await _visibleRows(
        _database.transactions.id.isIn(requested),
      );
      if (rows.length != requested.length) {
        throw StateError('transactions: lançamento não existe');
      }
      final transferIds = rows.map((row) => row.transferId).nonNulls;
      final otherSides = await _visibleRows(
        _database.transactions.transferId.isIn(transferIds),
      );
      final deleted = {...requested, ...otherSides.map((row) => row.id)};
      for (final id in deleted) {
        await _writer.softDelete(_database.transactions, id);
      }
      return deleted.toList();
    });
  }

  @override
  Future<void> restore(Iterable<String> ids) => _database.transaction(() async {
    for (final id in ids) {
      await _rows.restore(id);
    }
  });

  @override
  Future<void> setCategory(Iterable<String> ids, String categoryId) =>
      _database.transaction(() async {
        for (final id in ids) {
          final current = await _rows.findVisible(id);
          final isSameCategory = current.categoryId == categoryId;
          await _writer.update(
            _database.transactions,
            id,
            TransactionsCompanion(
              categoryId: Value(categoryId),
              // A subcategoria pertence à categoria antiga.
              subcategoryId: isSameCategory
                  ? const Value.absent()
                  : const Value(null),
            ),
          );
        }
      });

  /// O índice `transactions_uncategorized_idx` já reduz a busca aos sem
  /// categoria; a comparação ignora acentos, então é feita no Dart.
  @override
  Future<List<String>> findUncategorizedMatching(SimilarityKey key) async {
    final rows = await _visibleRows(_database.transactions.categoryId.isNull());
    return [
      for (final row in rows)
        if (key.matches(toTransaction(row, joinedTags: null))) row.id,
    ];
  }

  @override
  Future<void> addTag(Iterable<String> ids, String tag) async {
    final names = TransactionDraft.normalizeTags([tag]);
    if (names.isEmpty) throw ArgumentError('Informe a tag.');
    return _database.transaction(() async {
      for (final id in ids) {
        await _rows.findVisible(id);
        await _tags.link(id, names);
      }
    });
  }

  /// Fatura do lançamento editado: a escolhida à mão no [draft] ou, sem
  /// escolha, a que sai da data e dos dias do cartão (ADR 0010).
  static String? _statementMonthOf(
    TransactionDraft draft,
    BillingDays? billingDays,
  ) {
    if (draft.means is! CardMeans || billingDays == null) return null;
    final month =
        draft.statementMonth ?? billingDays.statementMonthOf(draft.date!);
    return month.toString();
  }

  /// Saída na conta de origem e entrada na de destino.
  static List<TransactionsCompanion> _transferSides(TransferDraft draft) {
    final amount = draft.amount!;
    TransactionsCompanion side(String accountId, Money signedAmount) =>
        TransactionsCompanion(
          date: Value(toStoredDate(draft.date!)),
          amountCents: Value(signedAmount.cents),
          description: Value(draft.description),
          accountId: Value(accountId),
          paymentMethod: Value(paymentMethodCode(PaymentMethod.transfer)),
        );
    return [
      side(draft.fromAccountId!, -amount),
      side(draft.toAccountId!, amount),
    ];
  }

  static void _checkIsBetweenAccounts(
    TransactionRow outgoing,
    TransactionRow incoming,
  ) {
    if (outgoing.accountId == null || incoming.accountId == null) {
      throw StateError(
        'Pagamento de fatura: exclua e registre de novo em vez de editar',
      );
    }
  }

  Future<({TransactionRow outgoing, TransactionRow incoming})> _transferRows(
    String transferId,
  ) async {
    final sides = await _visibleRows(
      _database.transactions.transferId.equals(transferId),
    );
    final outgoing = sides.where((row) => row.amountCents < 0);
    final incoming = sides.where((row) => row.amountCents > 0);
    if (outgoing.length != 1 || incoming.length != 1) {
      throw StateError('Transferência $transferId incompleta');
    }
    return (outgoing: outgoing.single, incoming: incoming.single);
  }

  Future<List<TransactionRow>> _visibleRows(Expression<bool> condition) =>
      (_database.select(
        _database.transactions,
      )..where((_) => _rows.isVisible() & condition)).get();

  static void _checkIsValid(Map<Object, String> problems) {
    if (problems.isNotEmpty) throw ArgumentError(problems.values.join(' '));
  }
}
