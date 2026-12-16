import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../sync/synced_writer.dart';
import 'household_rows.dart';

/// [CategorizationRuleRepository] sobre a tabela `categorization_rules`.
final class DriftCategorizationRuleRepository
    implements CategorizationRuleRepository {
  DriftCategorizationRuleRepository({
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
         table: database.categorizationRules,
         householdId: householdId,
       );

  final AppDatabase _database;
  final SyncedWriter _writer;
  final String _householdId;
  final IdGenerator _ids;
  final HouseholdRows<CategorizationRules, CategorizationRuleRow> _rows;

  @override
  Stream<List<CategorizationRule>> watchAll() {
    final query = _database.select(_database.categorizationRules)
      ..where((_) => _rows.isVisible())
      ..orderBy([(rule) => OrderingTerm.asc(rule.pattern)]);
    return query.watch().map((rows) => [for (final row in rows) _toRule(row)]);
  }

  @override
  Future<void> remember(SimilarityKey key, String categoryId) =>
      _database.transaction(() async {
        await _checkCategoryExists(categoryId);
        final existing = await _findRememberedRule(key);
        if (existing == null) {
          await _insert(
            field: key.field,
            matchType: MatchType.exact,
            pattern: key.pattern,
            categoryId: categoryId,
          );
          return;
        }
        if (existing.categoryId == categoryId) return;
        await _writer.update(
          _database.categorizationRules,
          existing.id,
          CategorizationRulesCompanion(categoryId: Value(categoryId)),
        );
      });

  @override
  Future<void> create(CategorizationRuleDraft draft) =>
      _database.transaction(() async {
        final categoryId = await _validatedCategoryOf(draft);
        await _failIfDuplicate(draft.matchType, draft.pattern);
        await _insert(
          // A importação compara a regra com o estabelecimento e com a
          // descrição; o campo só diz onde ela nasceu.
          field: MatchField.description,
          matchType: draft.matchType,
          pattern: draft.pattern,
          categoryId: categoryId,
        );
      });

  @override
  Future<void> update(String id, CategorizationRuleDraft draft) =>
      _database.transaction(() async {
        await _rows.findVisible(id);
        final categoryId = await _validatedCategoryOf(draft);
        await _failIfDuplicate(draft.matchType, draft.pattern, ignoring: id);
        await _writer.update(
          _database.categorizationRules,
          id,
          CategorizationRulesCompanion(
            matchType: Value(draft.matchType.storedValue),
            pattern: Value(draft.pattern),
            categoryId: Value(categoryId),
          ),
        );
      });

  @override
  Future<void> delete(String id) => _rows.softDelete(id);

  @override
  Future<void> restore(String id) => _database.transaction(() async {
    final deleted = await (_database.select(
      _database.categorizationRules,
    )..where((rule) => rule.id.equals(id))).getSingleOrNull();
    if (deleted != null) {
      await _failIfDuplicate(
        MatchType.fromStoredValue(deleted.matchType),
        deleted.pattern,
        ignoring: id,
      );
    }
    await _rows.restore(id);
  });

  Future<void> _insert({
    required MatchField field,
    required MatchType matchType,
    required String pattern,
    required String categoryId,
  }) => _writer.insert(
    _database.categorizationRules,
    CategorizationRulesCompanion.insert(
      id: _ids.newId(),
      householdId: _householdId,
      matchField: field.name,
      matchType: Value(matchType.storedValue),
      pattern: pattern,
      categoryId: categoryId,
      // Os instantes são preenchidos pelo SyncedWriter.
      createdAt: '',
      updatedAt: '',
    ),
  );

  Future<CategorizationRuleRow?> _findRememberedRule(SimilarityKey key) {
    final rules = _database.categorizationRules;
    return (_database.select(rules)..where(
          (rule) =>
              _rows.isVisible() &
              rule.matchField.equals(key.field.name) &
              rule.matchType.equals(MatchType.exact.storedValue) &
              rule.pattern.equals(key.pattern),
        ))
        .getSingleOrNull();
  }

  /// Duas regras com o mesmo tipo e o mesmo texto seriam redundantes, mesmo
  /// que tenham nascido em campos diferentes.
  Future<void> _failIfDuplicate(
    MatchType matchType,
    String pattern, {
    String? ignoring,
  }) async {
    final rules = _database.categorizationRules;
    final duplicate =
        await (_database.select(rules)
              ..where(
                (rule) =>
                    _rows.isVisible() &
                    rule.matchType.equals(matchType.storedValue) &
                    rule.pattern.equals(pattern) &
                    (ignoring == null
                        ? const Constant(true)
                        : rule.id.equals(ignoring).not()),
              )
              ..limit(1))
            .getSingleOrNull();
    if (duplicate != null) {
      throw RuleAlreadyExists(matchType: matchType, pattern: pattern);
    }
  }

  /// A categoria escolhida no [draft], depois de conferir que o rascunho é
  /// válido e que a categoria existe.
  Future<String> _validatedCategoryOf(CategorizationRuleDraft draft) async {
    final categoryId = draft.categoryId;
    if (!draft.isValid || categoryId == null) {
      throw ArgumentError.value(draft, 'draft', 'rascunho inválido');
    }
    await _checkCategoryExists(categoryId);
    return categoryId;
  }

  Future<void> _checkCategoryExists(String categoryId) async {
    final categories = _database.categories;
    final found =
        await (_database.select(categories)..where(
              (category) =>
                  category.id.equals(categoryId) &
                  category.householdId.equals(_householdId) &
                  category.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    if (found == null) {
      throw StateError('categories: categoria $categoryId não existe');
    }
  }

  CategorizationRule _toRule(CategorizationRuleRow row) => CategorizationRule(
    id: row.id,
    field: MatchField.values.byName(row.matchField),
    matchType: MatchType.fromStoredValue(row.matchType),
    pattern: row.pattern,
    categoryId: row.categoryId,
  );
}
