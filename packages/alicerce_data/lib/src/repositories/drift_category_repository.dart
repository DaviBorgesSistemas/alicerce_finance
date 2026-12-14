import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';

/// [CategoryRepository] sobre as tabelas `categories` e `category_groups`.
final class DriftCategoryRepository implements CategoryRepository {
  DriftCategoryRepository({
    required AppDatabase database,
    required String householdId,
  }) : _database = database,
       _householdId = householdId;

  final AppDatabase _database;
  final String _householdId;

  @override
  Stream<List<Category>> watchAll() {
    final categories = _database.categories;
    final groups = _database.categoryGroups;
    final query =
        _database.select(categories).join([
            innerJoin(groups, groups.id.equalsExp(categories.groupId)),
          ])
          ..where(
            categories.householdId.equals(_householdId) &
                categories.deletedAt.isNull() &
                groups.deletedAt.isNull(),
          )
          ..orderBy([
            OrderingTerm(expression: groups.sortOrder),
            OrderingTerm(expression: categories.sortOrder),
          ]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          _toCategory(row.readTable(categories), row.readTable(groups)),
      ],
    );
  }

  static Category _toCategory(CategoryRow row, CategoryGroupRow group) =>
      Category(
        id: row.id,
        code: row.code,
        name: row.name,
        description: row.description,
        iconName: row.icon,
        isArchived: row.archivedAt != null,
        group: CategoryGroup(
          id: group.id,
          code: group.code,
          name: group.name,
          kind: _kindOf(group.kind),
          colorHex: group.color,
        ),
      );

  /// Códigos da coluna `category_groups.kind` (`docs/banco/schema.sql`).
  static CategoryGroupKind _kindOf(String code) => switch (code) {
    'income' => CategoryGroupKind.income,
    'neutral' => CategoryGroupKind.neutral,
    'invest' => CategoryGroupKind.investment,
    _ => CategoryGroupKind.expense,
  };
}
