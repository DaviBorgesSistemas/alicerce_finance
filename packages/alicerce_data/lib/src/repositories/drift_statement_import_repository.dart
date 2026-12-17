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
    EntriesByMeans entriesByMeans, {
    StatementFilePeriod? cardPeriod,
    String? fileSha256,
  }) async {
    var newCount = 0;
    var duplicateCount = 0;
    var correctedCount = 0;
    var isFileAlreadyImported = false;
    for (final MapEntry(key: means, value: entries) in entriesByMeans.entries) {
      final candidates = await _classify(
        means,
        entries,
        cardPeriod: cardPeriod,
      );
      for (final candidate in candidates) {
        candidate.isDuplicate ? duplicateCount++ : newCount++;
        if (candidate.needsCorrection) correctedCount++;
      }
      isFileAlreadyImported =
          isFileAlreadyImported ||
          fileSha256 != null && await _isFileImported(means, fileSha256);
    }
    return StatementImportPreview(
      newCount: newCount,
      duplicateCount: duplicateCount,
      correctedCount: correctedCount,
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
    // Lidas antes da transação: só a planilha traz nomes de categoria.
    final categories =
        entriesByMeans.values.any((entries) => entries.any(_hasCategoryNames))
        ? await DriftCategoryRepository(
            database: _database,
            householdId: _householdId,
          ).watchAll().first
        : const <Category>[];
    return _database.transaction(() async {
      final results = [
        for (final MapEntry(key: means, value: entries)
            in entriesByMeans.entries)
          await _import(
            means: means,
            source: source,
            entries: entries,
            categories: categories,
            cardPeriod: cardPeriod,
            fileName: fileName,
            fileSha256: fileSha256,
          ),
      ];
      return _totalOf(results);
    });
  }

  static StatementImportResult _totalOf(List<StatementImportResult> results) =>
      StatementImportResult(
        batchIds: [for (final result in results) ...result.batchIds],
        insertedCount: results.fold(0, (sum, r) => sum + r.insertedCount),
        duplicateCount: results.fold(0, (sum, r) => sum + r.duplicateCount),
        categorizedCount: results.fold(0, (sum, r) => sum + r.categorizedCount),
        correctedCount: results.fold(0, (sum, r) => sum + r.correctedCount),
      );

  /// Grava um lote: os lançamentos de um só destino.
  Future<StatementImportResult> _import({
    required PaymentMeans means,
    required StatementSource source,
    required List<StatementEntry> entries,
    required List<Category> categories,
    required StatementFilePeriod? cardPeriod,
    String? fileName,
    String? fileSha256,
  }) async {
    final candidates = await _classify(means, entries, cardPeriod: cardPeriod);
    final paymentCategoryId = candidates.any((c) => c.isPayment)
        ? await _references.statementPaymentCategoryId()
        : null;
    final toCorrect = [
      for (final candidate in candidates)
        if (candidate.needsCorrection) candidate,
    ];
    for (final candidate in toCorrect) {
      final storedId = candidate.stored!.id;
      await _writer.update(
        _database.transactions,
        storedId,
        _statementColumns(
          candidate.placement,
          transactionId: storedId,
          paymentCategoryId: paymentCategoryId,
        ),
      );
    }
    final newOnes = [
      for (final candidate in candidates)
        if (!candidate.isDuplicate) candidate,
    ];
    final categorizationRules = await _loadCategorizationRules();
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
      final categoryId = candidate.isPayment
          ? paymentCategoryId
          : _categoryNamedInFile(entry, categories)?.id ??
                categorizationRules.categoryIdFor(
                  merchant: entry.merchant,
                  description: entry.description,
                );
      if (categoryId != null) categorizedCount++;
      final transactionId = _ids.newId();
      await _writer.insert(
        _database.transactions,
        _statementColumns(
          candidate.placement,
          transactionId: transactionId,
          paymentCategoryId: paymentCategoryId,
        ).copyWith(
          id: Value(transactionId),
          householdId: Value(_householdId),
          date: Value(toStoredDate(entry.date)),
          amountCents: Value(entry.amount.cents),
          categoryId: Value(categoryId),
          merchant: Value(entry.merchant),
          description: Value(entry.description),
          accountId: Value(means is AccountMeans ? means.accountId : null),
          cardId: Value(means is CardMeans ? means.cardId : null),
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
      batchIds: [batchId],
      insertedCount: newOnes.length,
      duplicateCount: entries.length - newOnes.length,
      categorizedCount: categorizedCount,
      correctedCount: toCorrect.length,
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

  /// Marca cada lançamento do arquivo como novo ou repetido e diz em que
  /// fatura ele entra.
  Future<List<_Candidate>> _classify(
    PaymentMeans means,
    List<StatementEntry> entries, {
    required StatementFilePeriod? cardPeriod,
  }) async {
    final billingDays = await _references.billingDaysOf(means);
    final placements = billingDays == null
        ? null
        : placeOnCardStatements(
            entries,
            billingDays: billingDays,
            period: cardPeriod,
          );
    final isStatementKnown =
        billingDays != null &&
        cardPeriod?.statementMonthFor(billingDays) != null;
    final hashes = statementDedupHashes(entries);
    final storedByExternalId = await _storedEntries(
      means,
      column: 'external_id',
      values: [for (final entry in entries) ?entry.externalId],
    );
    final storedByHash = await _storedEntries(
      means,
      column: 'dedup_hash',
      values: hashes,
    );

    // O banco recusa dois lançamentos com o mesmo `external_id` no destino;
    // se o próprio arquivo o repete, só o primeiro entra.
    final seenExternalIds = <String>{};
    return [
      for (final (index, entry) in entries.indexed)
        _Candidate(
          entry: entry,
          hash: hashes[index],
          placement: placements?[index],
          isRepeatedInFile:
              entry.externalId != null &&
              !seenExternalIds.add(entry.externalId!),
          stored:
              storedByExternalId[entry.externalId] ??
              storedByHash[hashes[index]],
          isStatementKnown: isStatementKnown,
        ),
    ];
  }

  /// Os lançamentos já gravados neste destino, inclusive os excluídos, cuja
  /// [column] (`external_id` ou `dedup_hash`) está em [values].
  Future<Map<String, _StoredEntry>> _storedEntries(
    PaymentMeans means, {
    required String column,
    required List<String> values,
  }) async {
    final meansColumn = switch (means) {
      AccountMeans() => 'account_id',
      CardMeans() => 'card_id',
    };
    final found = <String, _StoredEntry>{};
    for (var start = 0; start < values.length; start += _lookupChunkSize) {
      final end = start + _lookupChunkSize;
      final chunk = values.sublist(
        start,
        end > values.length ? values.length : end,
      );
      final marks = List.filled(chunk.length, '?').join(', ');
      final rows = await _database
          .customSelect(
            'SELECT $column AS value, id, statement_month, transfer_id, '
            'deleted_at FROM transactions '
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
      for (final row in rows) {
        found[row.read<String>('value')] = _StoredEntry(
          id: row.read<String>('id'),
          statementMonth: row.read<String?>('statement_month'),
          isPayment: row.read<String?>('transfer_id') != null,
          isDeleted: row.read<String?>('deleted_at') != null,
        );
      }
    }
    return found;
  }

  /// Fatura e, num pagamento, a marca que o tira das compras.
  ///
  /// O pagamento feito pelo app é um par ligado por `transfer_id`; o que vem
  /// do extrato só tem o lado do cartão, e o `transfer_id` aponta para ele
  /// mesmo.
  static TransactionsCompanion _statementColumns(
    CardStatementPlacement? placement, {
    required String transactionId,
    required String? paymentCategoryId,
  }) {
    if (placement == null) return const TransactionsCompanion();
    final month = Value(placement.month.toString());
    if (!placement.isPayment) {
      return TransactionsCompanion(statementMonth: month);
    }
    return TransactionsCompanion(
      statementMonth: month,
      transferId: Value(transactionId),
      categoryId: Value(paymentCategoryId),
    );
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

  /// As regras de categorização da família. Regras de categorias excluídas
  /// são ignoradas.
  Future<CategorizationRuleSet> _loadCategorizationRules() async {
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
                    rule.deletedAt.isNull(),
              )
              ..orderBy([(rule) => OrderingTerm.asc(rule.priority)]))
            .get();
    return CategorizationRuleSet([
      for (final row in rows)
        if (liveCategoryIds.contains(row.categoryId))
          CategorizationRule(
            id: row.id,
            field: MatchField.values.byName(row.matchField),
            matchType: MatchType.fromStoredValue(row.matchType),
            pattern: row.pattern,
            categoryId: row.categoryId,
          ),
    ]);
  }
}

final class _Candidate {
  const _Candidate({
    required this.entry,
    required this.hash,
    required this.placement,
    required this.isRepeatedInFile,
    required this.stored,
    required this.isStatementKnown,
  });

  final StatementEntry entry;
  final String hash;

  /// A fatura do lançamento; `null` numa conta.
  final CardStatementPlacement? placement;
  final bool isRepeatedInFile;

  /// O mesmo lançamento, se já foi importado antes.
  final _StoredEntry? stored;

  /// O arquivo diz de que fatura são os lançamentos.
  final bool isStatementKnown;

  bool get isDuplicate => isRepeatedInFile || stored != null;

  bool get isPayment => placement?.isPayment ?? false;

  /// O que está gravado difere da fatura que o banco informa.
  bool get needsCorrection {
    final (stored, placement) = (this.stored, this.placement);
    if (stored == null || placement == null) return false;
    if (!isStatementKnown || isRepeatedInFile || stored.isDeleted) return false;
    return stored.statementMonth != placement.month.toString() ||
        placement.isPayment && !stored.isPayment;
  }
}

/// O que interessa de um lançamento já gravado.
final class _StoredEntry {
  const _StoredEntry({
    required this.id,
    required this.statementMonth,
    required this.isPayment,
    required this.isDeleted,
  });

  final String id;
  final String? statementMonth;
  final bool isPayment;
  final bool isDeleted;
}
