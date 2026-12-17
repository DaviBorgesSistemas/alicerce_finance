import 'dart:async';

import 'package:alicerce_core/alicerce_core.dart';

/// Repositórios em memória para os testes da tela de lançamentos.

final class FakeCategoryRepository implements CategoryRepository {
  FakeCategoryRepository(this.categories);

  final List<Category> categories;

  @override
  Stream<List<Category>> watchAll() => Stream.value(categories);
}

/// Importação em memória: lançamentos cuja descrição está em
/// [knownDescriptions] contam como já importados.
final class FakeStatementImportRepository implements StatementImportRepository {
  FakeStatementImportRepository({
    this.knownDescriptions = const {},
    this.isFileAlreadyImported = false,
  });

  final Set<String> knownDescriptions;
  final bool isFileAlreadyImported;

  EntriesByMeans importedByMeans = const {};

  /// O destino, quando é um só.
  PaymentMeans get importedInto => importedByMeans.keys.single;
  final importedEntries = <StatementEntry>[];

  @override
  Future<StatementImportPreview> preview(
    EntriesByMeans entriesByMeans, {
    StatementFilePeriod? cardPeriod,
    String? fileSha256,
  }) async {
    final entries = entriesByMeans.values.expand((group) => group).toList();
    final duplicateCount = entries.where(_isKnown).length;
    return StatementImportPreview(
      newCount: entries.length - duplicateCount,
      duplicateCount: duplicateCount,
      isFileAlreadyImported: isFileAlreadyImported,
    );
  }

  @override
  Future<StatementImportResult> import({
    required EntriesByMeans entriesByMeans,
    required StatementSource source,
    StatementFilePeriod? cardPeriod,
    String? fileName,
    String? fileSha256,
  }) async {
    importedByMeans = entriesByMeans;
    final entries = entriesByMeans.values.expand((group) => group).toList();
    importedEntries.addAll(entries.where((entry) => !_isKnown(entry)));
    return StatementImportResult(
      batchIds: const ['lote-1'],
      insertedCount: importedEntries.length,
      duplicateCount: entries.length - importedEntries.length,
      categorizedCount: 0,
    );
  }

  bool _isKnown(StatementEntry entry) =>
      knownDescriptions.contains(entry.description);
}

final class FakeCategorizationRuleRepository
    implements CategorizationRuleRepository {
  FakeCategorizationRuleRepository([
    List<CategorizationRule> initial = const [],
  ]) : _rules = [...initial];

  final remembered = <SimilarityKey, String>{};
  final List<CategorizationRule> _rules;
  final _deleted = <String, CategorizationRule>{};
  final _changes = StreamController<void>.broadcast();
  var _nextId = 1;

  /// Faz a próxima leitura falhar (estado de erro da tela).
  bool shouldFail = false;

  /// Faz a próxima gravação falhar (erro ao salvar).
  bool shouldFailToSave = false;

  List<CategorizationRule> get rules => List.unmodifiable(_rules);

  @override
  Stream<List<CategorizationRule>> watchAll() async* {
    if (shouldFail) throw StateError('falha simulada');
    yield List.of(_rules);
    await for (final _ in _changes.stream) {
      yield List.of(_rules);
    }
  }

  @override
  Future<void> remember(SimilarityKey key, String categoryId) async =>
      remembered[key] = categoryId;

  @override
  Future<void> create(CategorizationRuleDraft draft) async {
    _failIfCannotSave();
    _failIfDuplicate(draft);
    _rules.add(_ruleFrom('regra-${_nextId++}', draft));
    _changes.add(null);
  }

  @override
  Future<void> update(String id, CategorizationRuleDraft draft) async {
    _failIfCannotSave();
    _failIfDuplicate(draft, ignoring: id);
    final index = _rules.indexWhere((rule) => rule.id == id);
    _rules[index] = _ruleFrom(id, draft);
    _changes.add(null);
  }

  @override
  Future<void> delete(String id) async {
    final index = _rules.indexWhere((rule) => rule.id == id);
    _deleted[id] = _rules.removeAt(index);
    _changes.add(null);
  }

  @override
  Future<void> restore(String id) async {
    _rules.add(_deleted.remove(id)!);
    _changes.add(null);
  }

  void _failIfCannotSave() {
    if (shouldFailToSave) throw StateError('falha simulada');
  }

  void _failIfDuplicate(CategorizationRuleDraft draft, {String? ignoring}) {
    final isDuplicate = _rules.any(
      (rule) =>
          rule.id != ignoring &&
          rule.matchType == draft.matchType &&
          rule.pattern == draft.pattern,
    );
    if (isDuplicate) {
      throw RuleAlreadyExists(
        matchType: draft.matchType,
        pattern: draft.pattern,
      );
    }
  }

  CategorizationRule _ruleFrom(String id, CategorizationRuleDraft draft) =>
      CategorizationRule(
        id: id,
        field: MatchField.description,
        matchType: draft.matchType,
        pattern: draft.pattern,
        categoryId: draft.categoryId!,
      );
}

final class FakeTransactionRepository implements TransactionRepository {
  FakeTransactionRepository([List<Transaction> initial = const []])
    : _transactions = [...initial];

  final List<Transaction> _transactions;
  final _deleted = <String, Transaction>{};
  final _transfers = <String, TransferDraft>{};
  final _changes = StreamController<void>.broadcast();
  var _nextId = 1;

  /// Faz a próxima leitura falhar (estado de erro da tela).
  bool shouldFail = false;

  /// O que cada edição recebeu, na ordem (a edição não muda a lista).
  final updates = <({String id, TransactionDraft draft})>[];

  List<Transaction> get transactions => List.unmodifiable(_transactions);
  Map<String, TransferDraft> get transfers => Map.unmodifiable(_transfers);

  @override
  Future<List<Transaction>> search(String text, {int limit = 8}) async {
    if (shouldFail) throw StateError('disco indisponível');
    final searchKey = normalizeForSearch(text);
    if (searchKey.isEmpty) return const [];
    final matching = [
      for (final transaction in _transactions)
        if (normalizeForSearch(
          '${transaction.merchant} ${transaction.description} '
          '${transaction.notes ?? ''} ${transaction.tags.join(' ')}',
        ).contains(searchKey))
          transaction,
    ]..sort((a, b) => b.date.compareTo(a.date));
    return matching.take(limit).toList();
  }

  @override
  Stream<List<Transaction>> watchMonth(Month month) async* {
    if (shouldFail) throw StateError('disco indisponível');
    yield _inMonth(month);
    await for (final _ in _changes.stream) {
      yield _inMonth(month);
    }
  }

  @override
  Stream<List<Transaction>> watchRecent({int limit = 5}) async* {
    if (shouldFail) throw StateError('disco indisponível');
    yield _mostRecent(limit);
    await for (final _ in _changes.stream) {
      yield _mostRecent(limit);
    }
  }

  @override
  Future<List<String>> create(TransactionDraft draft) async {
    if (!draft.isValid) throw ArgumentError(draft.problems().values.join());
    final ids = <String>[];
    for (final planned in planTransactions(
      draft,
      billingDays: const BillingDays(closingDay: 5, dueDay: 15),
    )) {
      final id = 'lanc-${_nextId++}';
      _transactions.add(
        Transaction(
          id: id,
          date: planned.date,
          amount: planned.amount,
          means: draft.means!,
          statementMonth: planned.statementMonth,
          categoryId: draft.categoryId,
          merchant: draft.merchant,
          description: draft.description,
          tags: draft.tags,
        ),
      );
      ids.add(id);
    }
    _emit();
    return ids;
  }

  @override
  Future<List<String>> createAll(List<TransactionDraft> drafts) async => [
    for (final draft in drafts) ...await create(draft),
  ];

  @override
  Future<void> update(String id, TransactionDraft draft) async {
    updates.add((id: id, draft: draft));
  }

  @override
  Future<String> createTransfer(TransferDraft draft) async {
    if (!draft.isValid) throw ArgumentError(draft.problems().values.join());
    final transferId = 'transf-${_nextId++}';
    _transfers[transferId] = draft;
    for (final (accountId, amount) in [
      (draft.fromAccountId!, -draft.amount!),
      (draft.toAccountId!, draft.amount!),
    ]) {
      _transactions.add(
        Transaction(
          id: 'lanc-${_nextId++}',
          date: draft.date!,
          amount: amount,
          means: AccountMeans(accountId),
          description: draft.description,
          transferId: transferId,
        ),
      );
    }
    _emit();
    return transferId;
  }

  @override
  Future<TransferDraft> findTransfer(String transferId) async =>
      _transfers[transferId]!;

  @override
  Future<void> updateTransfer(String transferId, TransferDraft draft) async {}

  @override
  Future<List<String>> delete(Iterable<String> ids) async {
    final deleted = ids.toList();
    for (final id in deleted) {
      final index = _transactions.indexWhere((t) => t.id == id);
      _deleted[id] = _transactions.removeAt(index);
    }
    _emit();
    return deleted;
  }

  @override
  Future<void> restore(Iterable<String> ids) async {
    for (final id in ids) {
      _transactions.add(_deleted.remove(id)!);
    }
    _emit();
  }

  @override
  Future<void> setCategory(Iterable<String> ids, String categoryId) async {
    for (final id in ids) {
      final index = _transactions.indexWhere((t) => t.id == id);
      final current = _transactions[index];
      _transactions[index] = Transaction(
        id: current.id,
        date: current.date,
        amount: current.amount,
        means: current.means,
        categoryId: categoryId,
        merchant: current.merchant,
        description: current.description,
        tags: current.tags,
      );
    }
    _emit();
  }

  @override
  Future<List<String>> findUncategorizedMatching(SimilarityKey key) async => [
    for (final transaction in _transactions)
      if (transaction.isUncategorized && key.matches(transaction))
        transaction.id,
  ];

  @override
  Future<void> addTag(Iterable<String> ids, String tag) async {}

  List<Transaction> _inMonth(Month month) => [
    for (final transaction in _transactions)
      if (month.contains(transaction.date)) transaction,
  ];

  List<Transaction> _mostRecent(int limit) => ([
    ..._transactions,
  ]..sort((a, b) => b.date.compareTo(a.date))).take(limit).toList();

  void _emit() => _changes.add(null);
}
