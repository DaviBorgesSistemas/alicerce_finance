import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../importacao/statement_fingerprint.dart';
import '../sync/synced_writer.dart';
import 'drift_category_repository.dart';
import 'tag_links.dart';
import 'transaction_references.dart';

/// Quantos valores vão numa consulta `IN (...)`: o SQLite limita as
/// variáveis de uma consulta.
const _lookupChunkSize = 500;

/// [StatementImportRepository] sobre `import_batches` e `transactions`.
///
/// Um lançamento do extrato já existe se o banco o identifica (`external_id`)
/// ou se a "digital" dele (`dedup_hash`) já está gravada neste destino. A
/// conferência inclui os excluídos: quem apagou um lançamento importado não
/// quer vê-lo voltar ao importar de novo.
final class DriftStatementImportRepository
    implements StatementImportRepository {
  DriftStatementImportRepository({
    required AppDatabase database,
    required SyncedWriter writer,
    required String householdId,
    IdGenerator ids = const UuidV7Generator(),
  }) : _database = database,
       _writer = writer,
       _householdId = householdId,
       _ids = ids,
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
  final TransactionReferences _references;
  final TagLinks _tags;

  @override
  Future<StatementImportPreview> preview(
    PaymentMeans means,
    List<StatementEntry> entries, {
    String? fileSha256,
  }) async {
    await _references.billingDaysOf(means);
    final candidates = await _classify(means, entries);
    return StatementImportPreview(
      newCount: candidates.where((candidate) => !candidate.isDuplicate).length,
      duplicateCount: candidates.where((c) => c.isDuplicate).length,
      isFileAlreadyImported:
          fileSha256 != null && await _isFileImported(means, fileSha256),
    );
  }

  @override
  Future<StatementImportResult> import({
    required PaymentMeans means,
    required StatementSource source,
    required List<StatementEntry> entries,
    String? fileName,
    String? fileSha256,
  }) async {
    // Lidas antes da transação: só a planilha traz nomes de categoria.
    final categories = entries.any(_hasCategoryNames)
        ? await DriftCategoryRepository(
            database: _database,
            householdId: _householdId,
          ).watchAll().first
        : const <Category>[];
    return _database.transaction(
      () => _import(
        means: means,
        source: source,
        entries: entries,
        categories: categories,
        fileName: fileName,
        fileSha256: fileSha256,
      ),
    );
  }

  Future<StatementImportResult> _import({
    required PaymentMeans means,
    required StatementSource source,
    required List<StatementEntry> entries,
    required List<Category> categories,
    String? fileName,
    String? fileSha256,
  }) async {
    final billingDays = await _references.billingDaysOf(means);
    final candidates = await _classify(means, entries);
    final newOnes = [
      for (final candidate in candidates)
        if (!candidate.isDuplicate) candidate,
    ];
    final categoryByDescription = await _categoryRulesByDescription();
    final batchId = _ids.newId();
    await _writer.insert(
      _database.importBatches,
      ImportBatchesCompanion.insert(
        id: batchId,
        householdId: _householdId,
        accountId: Value(means is AccountMeans ? means.accountId : null),
        cardId: Value(means is CardMeans ? means.cardId : null),
        source: source.storedValue,
        fileName: Value(fileName),
        fileSha256: Value(fileSha256),
        totalRows: Value(entries.length),
        inserted: Value(newOnes.length),
        duplicates: Value(entries.length - newOnes.length),
        // Os instantes são preenchidos pelo SyncedWriter.
        createdAt: '',
        updatedAt: '',
      ),
    );

    var categorizedCount = 0;
    for (final candidate in newOnes) {
      final entry = candidate.entry;
      final categoryId =
          _categoryNamedInFile(entry, categories)?.id ??
          categoryByDescription[normalizeForSearch(entry.description)];
      if (categoryId != null) categorizedCount++;
      final transactionId = _ids.newId();
      await _writer.insert(
        _database.transactions,
        TransactionsCompanion(
          id: Value(transactionId),
          householdId: Value(_householdId),
          date: Value(toStoredDate(entry.date)),
          amountCents: Value(entry.amount.cents),
          categoryId: Value(categoryId),
          merchant: Value(entry.merchant),
          description: Value(entry.description),
          accountId: Value(means is AccountMeans ? means.accountId : null),
          cardId: Value(means is CardMeans ? means.cardId : null),
          statementMonth: Value(
            billingDays?.statementMonthOf(entry.date).toString(),
          ),
          externalId: Value(entry.externalId),
          dedupHash: Value(candidate.hash),
          importBatchId: Value(batchId),
          createdAt: const Value(''),
          updatedAt: const Value(''),
        ),
      );
      await _tags.link(
        transactionId,
        TransactionDraft.normalizeTags([?entry.tagName]),
      );
    }
    return StatementImportResult(
      batchId: batchId,
      insertedCount: newOnes.length,
      duplicateCount: entries.length - newOnes.length,
      categorizedCount: categorizedCount,
    );
  }

  static bool _hasCategoryNames(StatementEntry entry) =>
      entry.classificationName != null || entry.categoryName != null;

  /// A categoria que o próprio arquivo diz (planilha); `null` se ele não diz
  /// ou se o nome não bate com nenhuma categoria da família.
  static Category? _categoryNamedInFile(
    StatementEntry entry,
    List<Category> categories,
  ) => _hasCategoryNames(entry)
      ? matchCategoryByName(
          categories,
          classificationName: entry.classificationName,
          categoryName: entry.categoryName,
        )
      : null;

  /// Marca cada lançamento do arquivo como novo ou repetido.
  Future<List<_Candidate>> _classify(
    PaymentMeans means,
    List<StatementEntry> entries,
  ) async {
    final hashes = statementDedupHashes(entries);
    final externalIds = [
      for (final entry in entries)
        if (entry.externalId != null) entry.externalId!,
    ];
    final knownExternalIds = await _storedValues(
      means,
      column: 'external_id',
      values: externalIds,
    );
    final knownHashes = await _storedValues(
      means,
      column: 'dedup_hash',
      values: hashes,
    );

    // O banco recusa dois lançamentos com o mesmo `external_id` no destino;
    // se o próprio arquivo o repete, só o primeiro entra.
    final seenExternalIds = <String>{};
    return [
      for (var index = 0; index < entries.length; index++)
        _Candidate(
          entry: entries[index],
          hash: hashes[index],
          isDuplicate: _isDuplicate(
            entries[index],
            hashes[index],
            knownExternalIds: knownExternalIds,
            knownHashes: knownHashes,
            seenExternalIds: seenExternalIds,
          ),
        ),
    ];
  }

  static bool _isDuplicate(
    StatementEntry entry,
    String hash, {
    required Set<String> knownExternalIds,
    required Set<String> knownHashes,
    required Set<String> seenExternalIds,
  }) {
    final externalId = entry.externalId;
    if (externalId != null && !seenExternalIds.add(externalId)) return true;
    if (externalId != null && knownExternalIds.contains(externalId)) {
      return true;
    }
    return knownHashes.contains(hash);
  }

  /// Dos [values] da [column] (`external_id` ou `dedup_hash`), os que já
  /// estão gravados neste destino, inclusive em lançamentos excluídos.
  Future<Set<String>> _storedValues(
    PaymentMeans means, {
    required String column,
    required List<String> values,
  }) async {
    final meansColumn = switch (means) {
      AccountMeans() => 'account_id',
      CardMeans() => 'card_id',
    };
    final found = <String>{};
    for (var start = 0; start < values.length; start += _lookupChunkSize) {
      final end = start + _lookupChunkSize;
      final chunk = values.sublist(
        start,
        end > values.length ? values.length : end,
      );
      final marks = List.filled(chunk.length, '?').join(', ');
      final rows = await _database
          .customSelect(
            'SELECT $column AS value FROM transactions '
            'WHERE household_id = ? AND $meansColumn = ? '
            'AND $column IN ($marks)',
            variables: [
              Variable<String>(_householdId),
              Variable<String>(means.id),
              for (final value in chunk) Variable<String>(value),
            ],
            readsFrom: {_database.transactions},
          )
          .get();
      found.addAll(rows.map((row) => row.read<String>('value')));
    }
    return found;
  }

  Future<bool> _isFileImported(PaymentMeans means, String fileSha256) async {
    final batches = _database.importBatches;
    final meansColumn = switch (means) {
      AccountMeans() => batches.accountId,
      CardMeans() => batches.cardId,
    };
    final found =
        await (_database.select(batches)
              ..where(
                (batch) =>
                    batch.householdId.equals(_householdId) &
                    batch.deletedAt.isNull() &
                    batch.fileSha256.equals(fileSha256) &
                    meansColumn.equals(means.id),
              )
              ..limit(1))
            .getSingleOrNull();
    return found != null;
  }

  /// Categoria de cada texto com regra, pelo texto normalizado. Uma regra
  /// guardada pelo estabelecimento ("Padaria Pão Quente") vale para o texto
  /// do banco ("PADARIA PAO QUENTE"): no extrato só há um texto. Regras de
  /// categorias excluídas são ignoradas.
  Future<Map<String, String>> _categoryRulesByDescription() async {
    final rules = _database.categorizationRules;
    final categories = _database.categories;
    final liveCategoryIds =
        (await (_database.select(categories)..where(
                  (category) =>
                      category.householdId.equals(_householdId) &
                      category.deletedAt.isNull(),
                ))
                .get())
            .map((category) => category.id)
            .toSet();
    final rows =
        await (_database.select(rules)
              ..where(
                (rule) =>
                    rule.householdId.equals(_householdId) &
                    rule.deletedAt.isNull() &
                    rule.matchType.equals('exact'),
              )
              ..orderBy([(rule) => OrderingTerm.asc(rule.priority)]))
            .get();
    final categoryByPattern = <String, String>{};
    for (final rule in rows) {
      if (!liveCategoryIds.contains(rule.categoryId)) continue;
      categoryByPattern.putIfAbsent(rule.pattern, () => rule.categoryId);
    }
    return categoryByPattern;
  }
}

final class _Candidate {
  const _Candidate({
    required this.entry,
    required this.hash,
    required this.isDuplicate,
  });

  final StatementEntry entry;
  final String hash;
  final bool isDuplicate;
}
