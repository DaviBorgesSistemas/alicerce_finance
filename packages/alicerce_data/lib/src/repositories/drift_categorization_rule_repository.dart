import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../sync/synced_writer.dart';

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
       _ids = ids;

  /// Por enquanto só existem regras de texto idêntico; "contém" e "começa
  /// com" ficam para quando houver tela de regras.
  static const _exactMatch = 'exact';

  final AppDatabase _database;
  final SyncedWriter _writer;
  final String _householdId;
  final IdGenerator _ids;

  @override
  Future<void> remember(SimilarityKey key, String categoryId) =>
      _database.transaction(() async {
        await _checkCategoryExists(categoryId);
        final existing = await _findRule(key);
        if (existing == null) {
          await _writer.insert(
            _database.categorizationRules,
            CategorizationRulesCompanion.insert(
              id: _ids.newId(),
              householdId: _householdId,
              matchField: key.field.name,
              matchType: const Value(_exactMatch),
              pattern: key.pattern,
              categoryId: categoryId,
              // Os instantes são preenchidos pelo SyncedWriter.
              createdAt: '',
              updatedAt: '',
            ),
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

  Future<CategorizationRule?> _findRule(SimilarityKey key) {
    final rules = _database.categorizationRules;
    return (_database.select(rules)..where(
          (rule) =>
              rule.householdId.equals(_householdId) &
              rule.deletedAt.isNull() &
              rule.matchField.equals(key.field.name) &
              rule.matchType.equals(_exactMatch) &
              rule.pattern.equals(key.pattern),
        ))
        .getSingleOrNull();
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
}
