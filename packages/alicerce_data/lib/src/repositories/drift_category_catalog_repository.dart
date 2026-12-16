import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../sync/synced_writer.dart';
import 'household_rows.dart';

/// [CategoryCatalogRepository] sobre as tabelas `category_groups`,
/// `categories` e `subcategories`.
final class DriftCategoryCatalogRepository
    implements CategoryCatalogRepository {
  DriftCategoryCatalogRepository({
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
       _groupRows = HouseholdRows(
         database: database,
         writer: writer,
         table: database.categoryGroups,
         householdId: householdId,
       ),
       _categoryRows = HouseholdRows(
         database: database,
         writer: writer,
         table: database.categories,
         householdId: householdId,
       ),
       _subcategoryRows = HouseholdRows(
         database: database,
         writer: writer,
         table: database.subcategories,
         householdId: householdId,
       );

  final AppDatabase _database;
  final SyncedWriter _writer;
  final String _householdId;
  final IdGenerator _ids;
  final DateTime Function() _now;
  final HouseholdRows<CategoryGroups, CategoryGroupRow> _groupRows;
  final HouseholdRows<Categories, CategoryRow> _categoryRows;
  final HouseholdRows<Subcategories, SubcategoryRow> _subcategoryRows;

  // ---------------------------------------------------------------------
  // Leitura
  // ---------------------------------------------------------------------

  @override
  Stream<List<CategoryGroup>> watchGroups() {
    final query = _database.select(_database.categoryGroups)
      ..where((_) => _groupRows.isVisible())
      ..orderBy(_groupOrder);
    return query.watch().map((rows) => [for (final row in rows) _toGroup(row)]);
  }

  /// Ordem das categorias (classificação, depois cadastro): as subcategorias
  /// saem agrupadas pela posição da categoria dona.
  @override
  Stream<List<Subcategory>> watchSubcategories() {
    final subcategories = _database.subcategories;
    final categories = _database.categories;
    final query =
        _database.select(subcategories).join([
            innerJoin(
              categories,
              categories.id.equalsExp(subcategories.categoryId),
            ),
          ])
          ..where(
            subcategories.householdId.equals(_householdId) &
                subcategories.deletedAt.isNull(),
          )
          ..orderBy([
            OrderingTerm(expression: categories.sortOrder),
            OrderingTerm(expression: categories.id),
            OrderingTerm(expression: subcategories.sortOrder),
            OrderingTerm(expression: subcategories.id),
          ]);
    return query.watch().map(
      (rows) => [
        for (final row in rows) _toSubcategory(row.readTable(subcategories)),
      ],
    );
  }

  /// Usa o índice `transactions_household_category_date_idx` para as
  /// categorias; as subcategorias são poucas e saem da mesma tabela.
  @override
  Stream<CategoryUsage> watchUsage() {
    final query = _database.customSelect(
      'SELECT category_id, subcategory_id, COUNT(*) AS total '
      'FROM transactions '
      'WHERE household_id = ?1 AND deleted_at IS NULL '
      '  AND category_id IS NOT NULL '
      'GROUP BY category_id, subcategory_id',
      variables: [Variable(_householdId)],
      readsFrom: {_database.transactions},
    );
    return query.watch().map((rows) {
      final byCategory = <String, int>{};
      final bySubcategory = <String, int>{};
      for (final row in rows) {
        final total = row.read<int>('total');
        final categoryId = row.read<String>('category_id');
        byCategory[categoryId] = (byCategory[categoryId] ?? 0) + total;
        final subcategoryId = row.read<String?>('subcategory_id');
        if (subcategoryId != null) bySubcategory[subcategoryId] = total;
      }
      return CategoryUsage(
        transactionsByCategoryId: byCategory,
        transactionsBySubcategoryId: bySubcategory,
      );
    });
  }

  // ---------------------------------------------------------------------
  // Classificações
  // ---------------------------------------------------------------------

  @override
  Future<String> createGroup(CategoryGroupDraft draft) {
    _checkIsValid(draft.problems().values);
    return _database.transaction(() async {
      await _checkGroupNameIsFree(draft.name);
      final id = _ids.newId();
      await _writer.insert(
        _database.categoryGroups,
        CategoryGroupsCompanion(
          id: Value(id),
          householdId: Value(_householdId),
          name: Value(draft.name),
          kind: Value(_kindCode(draft.kind)),
          color: Value(draft.colorHex),
          sortOrder: Value(await _nextGroupOrder()),
          // Os instantes são preenchidos pelo SyncedWriter.
          createdAt: const Value(''),
          updatedAt: const Value(''),
        ),
      );
      return id;
    });
  }

  @override
  Future<void> updateGroup(String id, CategoryGroupDraft draft) {
    _checkIsValid(draft.problems().values);
    return _database.transaction(() async {
      await _groupRows.findVisible(id);
      await _checkGroupNameIsFree(draft.name, exceptId: id);
      await _writer.update(
        _database.categoryGroups,
        id,
        CategoryGroupsCompanion(
          name: Value(draft.name),
          color: Value(draft.colorHex),
        ),
      );
    });
  }

  @override
  Future<void> deleteGroup(String id) {
    return _database.transaction(() async {
      final group = await _groupRows.findVisible(id);
      if (group.code != null) throw const GroupCannotBeDeleted.isDefault();
      final categories = await _categoriesOfGroup(id);
      if (categories.isNotEmpty) {
        throw const GroupCannotBeDeleted.hasCategories();
      }
      await _groupRows.softDelete(id);
    });
  }

  @override
  Future<void> restoreGroup(String id) => _groupRows.restore(id);

  @override
  Future<void> moveGroup(String id, MoveDirection direction) {
    return _database.transaction(() async {
      await _groupRows.findVisible(id);
      final siblings =
          await (_database.select(_database.categoryGroups)
                ..where((_) => _groupRows.isVisible())
                ..orderBy(_groupOrder))
              .get();
      await _applyMove(
        orderedIds: [for (final row in siblings) row.id],
        currentOrders: {for (final row in siblings) row.id: row.sortOrder},
        movedId: id,
        direction: direction,
        saveOrder: (rowId, order) => _writer.update(
          _database.categoryGroups,
          rowId,
          CategoryGroupsCompanion(sortOrder: Value(order)),
        ),
      );
    });
  }

  // ---------------------------------------------------------------------
  // Categorias
  // ---------------------------------------------------------------------

  @override
  Future<String> createCategory(CategoryDraft draft) {
    _checkIsValid(draft.problems().values);
    return _database.transaction(() async {
      await _checkGroupAcceptsCategories(draft.groupId);
      await _checkCategoryNameIsFree(draft.name);
      final id = _ids.newId();
      await _writer.insert(
        _database.categories,
        CategoriesCompanion(
          id: Value(id),
          householdId: Value(_householdId),
          groupId: Value(draft.groupId),
          name: Value(draft.name),
          description: Value(draft.description),
          icon: Value(draft.iconName),
          sortOrder: Value(await _nextCategoryOrder(draft.groupId)),
          createdAt: const Value(''),
          updatedAt: const Value(''),
        ),
      );
      return id;
    });
  }

  @override
  Future<void> updateCategory(String id, CategoryDraft draft) {
    _checkIsValid(draft.problems().values);
    return _database.transaction(() async {
      final category = await _categoryRows.findVisible(id);
      await _checkCategoryNameIsFree(draft.name, exceptId: id);
      final isChangingGroup = category.groupId != draft.groupId;
      if (isChangingGroup) {
        if (_isManagedByApp(category)) throw const CategoryManagedByApp();
        await _checkGroupAcceptsCategories(draft.groupId);
      }
      await _writer.update(
        _database.categories,
        id,
        CategoriesCompanion(
          name: Value(draft.name),
          description: Value(draft.description),
          icon: Value(draft.iconName),
          groupId: Value(draft.groupId),
          // Na classificação nova, a categoria entra no fim da lista.
          sortOrder: isChangingGroup
              ? Value(await _nextCategoryOrder(draft.groupId))
              : const Value.absent(),
        ),
      );
    });
  }

  @override
  Future<void> setCategoryArchived(String id, {required bool isArchived}) {
    return _database.transaction(() async {
      final category = await _categoryRows.findVisible(id);
      if (isArchived && _isManagedByApp(category)) {
        throw const CategoryManagedByApp();
      }
      await _writer.update(
        _database.categories,
        id,
        CategoriesCompanion(
          archivedAt: Value(isArchived ? formatInstant(_now()) : null),
        ),
      );
    });
  }

  @override
  Future<void> moveCategory(String id, MoveDirection direction) {
    return _database.transaction(() async {
      final category = await _categoryRows.findVisible(id);
      final siblings = await _categoriesOfGroup(category.groupId);
      await _applyMove(
        orderedIds: [for (final row in siblings) row.id],
        currentOrders: {for (final row in siblings) row.id: row.sortOrder},
        movedId: id,
        direction: direction,
        saveOrder: (rowId, order) => _writer.update(
          _database.categories,
          rowId,
          CategoriesCompanion(sortOrder: Value(order)),
        ),
      );
    });
  }

  // ---------------------------------------------------------------------
  // Subcategorias
  // ---------------------------------------------------------------------

  @override
  Future<String> createSubcategory(String categoryId, SubcategoryDraft draft) {
    _checkIsValid([?draft.problem]);
    return _database.transaction(() async {
      await _categoryRows.findVisible(categoryId);
      await _checkSubcategoryNameIsFree(categoryId, draft.name);
      final id = _ids.newId();
      await _writer.insert(
        _database.subcategories,
        SubcategoriesCompanion(
          id: Value(id),
          householdId: Value(_householdId),
          categoryId: Value(categoryId),
          name: Value(draft.name),
          sortOrder: Value(await _nextSubcategoryOrder(categoryId)),
          createdAt: const Value(''),
          updatedAt: const Value(''),
        ),
      );
      return id;
    });
  }

  @override
  Future<void> renameSubcategory(String id, SubcategoryDraft draft) {
    _checkIsValid([?draft.problem]);
    return _database.transaction(() async {
      final subcategory = await _subcategoryRows.findVisible(id);
      await _checkSubcategoryNameIsFree(
        subcategory.categoryId,
        draft.name,
        exceptId: id,
      );
      await _writer.update(
        _database.subcategories,
        id,
        SubcategoriesCompanion(name: Value(draft.name)),
      );
    });
  }

  @override
  Future<void> setSubcategoryArchived(String id, {required bool isArchived}) {
    return _database.transaction(() async {
      await _subcategoryRows.findVisible(id);
      await _writer.update(
        _database.subcategories,
        id,
        SubcategoriesCompanion(
          archivedAt: Value(isArchived ? formatInstant(_now()) : null),
        ),
      );
    });
  }

  @override
  Future<void> moveSubcategory(String id, MoveDirection direction) {
    return _database.transaction(() async {
      final subcategory = await _subcategoryRows.findVisible(id);
      final siblings = await _subcategoriesOfCategory(subcategory.categoryId);
      await _applyMove(
        orderedIds: [for (final row in siblings) row.id],
        currentOrders: {for (final row in siblings) row.id: row.sortOrder},
        movedId: id,
        direction: direction,
        saveOrder: (rowId, order) => _writer.update(
          _database.subcategories,
          rowId,
          SubcategoriesCompanion(sortOrder: Value(order)),
        ),
      );
    });
  }

  // ---------------------------------------------------------------------
  // Apoio
  // ---------------------------------------------------------------------

  static final _groupOrder = <OrderingTerm Function(CategoryGroups)>[
    (group) => OrderingTerm(expression: group.sortOrder),
    (group) => OrderingTerm(expression: group.id),
  ];

  /// Reescreve a posição dos irmãos depois de trocar [movedId] de lugar com
  /// o vizinho. Regrava a ordem de todos (0, 1, 2…) só se ela mudou, o que
  /// também conserta posições repetidas.
  Future<void> _applyMove({
    required List<String> orderedIds,
    required Map<String, int> currentOrders,
    required String movedId,
    required MoveDirection direction,
    required Future<void> Function(String id, int order) saveOrder,
  }) async {
    final from = orderedIds.indexOf(movedId);
    final to = direction == MoveDirection.up ? from - 1 : from + 1;
    if (to < 0 || to >= orderedIds.length) return;

    final reordered = [...orderedIds];
    reordered
      ..removeAt(from)
      ..insert(to, movedId);
    for (var position = 0; position < reordered.length; position++) {
      final id = reordered[position];
      if (currentOrders[id] != position) await saveOrder(id, position);
    }
  }

  Future<List<CategoryRow>> _categoriesOfGroup(String groupId) =>
      (_database.select(_database.categories)
            ..where(
              (c) => _categoryRows.isVisible() & c.groupId.equals(groupId),
            )
            ..orderBy([
              (c) => OrderingTerm(expression: c.sortOrder),
              (c) => OrderingTerm(expression: c.id),
            ]))
          .get();

  Future<List<SubcategoryRow>> _subcategoriesOfCategory(String categoryId) =>
      (_database.select(_database.subcategories)
            ..where(
              (s) =>
                  _subcategoryRows.isVisible() &
                  s.categoryId.equals(categoryId),
            )
            ..orderBy([
              (s) => OrderingTerm(expression: s.sortOrder),
              (s) => OrderingTerm(expression: s.id),
            ]))
          .get();

  Future<int> _nextGroupOrder() async {
    final groups = await (_database.select(
      _database.categoryGroups,
    )..where((_) => _groupRows.isVisible())).get();
    return _afterLast(groups.map((row) => row.sortOrder));
  }

  Future<int> _nextCategoryOrder(String groupId) async => _afterLast(
    (await _categoriesOfGroup(groupId)).map((row) => row.sortOrder),
  );

  Future<int> _nextSubcategoryOrder(String categoryId) async => _afterLast(
    (await _subcategoriesOfCategory(categoryId)).map((row) => row.sortOrder),
  );

  static int _afterLast(Iterable<int> orders) =>
      orders.fold(-1, (largest, order) => order > largest ? order : largest) +
      1;

  Future<void> _checkGroupAcceptsCategories(String groupId) async {
    final group = await _groupRows.findVisible(groupId);
    if (!_toGroup(group).acceptsFamilyCategories) {
      throw const GroupDoesNotAcceptCategories();
    }
  }

  /// Nome comparado sem acento nem maiúsculas, também nas arquivadas: o
  /// seletor não pode ter duas "Mercado".
  Future<void> _checkGroupNameIsFree(String name, {String? exceptId}) async {
    final groups = await (_database.select(
      _database.categoryGroups,
    )..where((_) => _groupRows.isVisible())).get();
    _checkNameIsFree(name, [
      for (final group in groups)
        if (group.id != exceptId) group.name,
    ]);
  }

  Future<void> _checkCategoryNameIsFree(String name, {String? exceptId}) async {
    final categories = await (_database.select(
      _database.categories,
    )..where((_) => _categoryRows.isVisible())).get();
    _checkNameIsFree(name, [
      for (final category in categories)
        if (category.id != exceptId) category.name,
    ]);
  }

  Future<void> _checkSubcategoryNameIsFree(
    String categoryId,
    String name, {
    String? exceptId,
  }) async {
    final siblings = await _subcategoriesOfCategory(categoryId);
    _checkNameIsFree(name, [
      for (final subcategory in siblings)
        if (subcategory.id != exceptId) subcategory.name,
    ]);
  }

  static void _checkNameIsFree(String name, Iterable<String> usedNames) {
    final wanted = normalizeForSearch(name);
    if (usedNames.any((used) => normalizeForSearch(used) == wanted)) {
      throw NameAlreadyUsed(name);
    }
  }

  static bool _isManagedByApp(CategoryRow row) =>
      DefaultCategoryCodes.managedByApp.contains(row.code);

  static void _checkIsValid(Iterable<String> problems) {
    if (problems.isNotEmpty) throw ArgumentError(problems.join(' '));
  }

  static CategoryGroup _toGroup(CategoryGroupRow row) => CategoryGroup(
    id: row.id,
    code: row.code,
    name: row.name,
    kind: _kindOf(row.kind),
    colorHex: row.color,
  );

  static Subcategory _toSubcategory(SubcategoryRow row) => Subcategory(
    id: row.id,
    categoryId: row.categoryId,
    name: row.name,
    isArchived: row.archivedAt != null,
  );

  /// Códigos da coluna `category_groups.kind` (`docs/banco/schema.sql`).
  static CategoryGroupKind _kindOf(String code) => switch (code) {
    'income' => CategoryGroupKind.income,
    'neutral' => CategoryGroupKind.neutral,
    'invest' => CategoryGroupKind.investment,
    _ => CategoryGroupKind.expense,
  };

  static String _kindCode(CategoryGroupKind kind) => switch (kind) {
    CategoryGroupKind.income => 'income',
    CategoryGroupKind.expense => 'expense',
    CategoryGroupKind.neutral => 'neutral',
    CategoryGroupKind.investment => 'invest',
  };
}
