import 'dart:async';

import 'package:alicerce_core/alicerce_core.dart';

/// Cadastro de categorias em memória para os testes de tela: serve de
/// [CategoryRepository] (seletores) e de [CategoryCatalogRepository] (tela
/// Categorias) ao mesmo tempo, e emite a lista nova a cada gravação, como os
/// streams do drift.
final class FakeCategoryCatalog
    implements CategoryRepository, CategoryCatalogRepository {
  FakeCategoryCatalog({
    required List<CategoryGroup> groups,
    required List<Category> categories,
    List<Subcategory> subcategories = const [],
    CategoryUsage usage = CategoryUsage.none,
  }) : _groups = [...groups],
       _categories = [...categories],
       _subcategories = [...subcategories],
       _usage = usage;

  final List<CategoryGroup> _groups;
  final List<Category> _categories;
  final List<Subcategory> _subcategories;
  final CategoryUsage _usage;
  final _deletedGroups = <String, CategoryGroup>{};
  final _changes = StreamController<void>.broadcast();
  var _nextId = 1;

  /// Faz a próxima leitura falhar (estado de erro da tela).
  bool shouldFail = false;

  List<CategoryGroup> get groups => List.unmodifiable(_groups);
  List<Category> get categories => List.unmodifiable(_categories);
  List<Subcategory> get subcategories => List.unmodifiable(_subcategories);

  Stream<T> _watch<T>(T Function() read) async* {
    if (shouldFail) throw StateError('disco indisponível');
    yield read();
    await for (final _ in _changes.stream) {
      yield read();
    }
  }

  @override
  Stream<List<Category>> watchAll() => _watch(() => categories);

  @override
  Stream<List<CategoryGroup>> watchGroups() => _watch(() => groups);

  @override
  Stream<List<Subcategory>> watchSubcategories() => _watch(() => subcategories);

  @override
  Stream<CategoryUsage> watchUsage() => _watch(() => _usage);

  void _notify() => _changes.add(null);

  // Classificações

  @override
  Future<String> createGroup(CategoryGroupDraft draft) async {
    _checkIsValid(draft.problems().values);
    _checkNameIsFree(draft.name, _groups.map((group) => group.name));
    final id = 'grupo-${_nextId++}';
    _groups.add(
      CategoryGroup(
        id: id,
        name: draft.name,
        kind: draft.kind,
        colorHex: draft.colorHex,
      ),
    );
    _notify();
    return id;
  }

  @override
  Future<void> updateGroup(String id, CategoryGroupDraft draft) async {
    _checkIsValid(draft.problems().values);
    _checkNameIsFree(
      draft.name,
      _groups.where((group) => group.id != id).map((group) => group.name),
    );
    final index = _groups.indexWhere((group) => group.id == id);
    final old = _groups[index];
    final updated = CategoryGroup(
      id: id,
      code: old.code,
      name: draft.name,
      kind: old.kind,
      colorHex: draft.colorHex,
    );
    _groups[index] = updated;
    for (var i = 0; i < _categories.length; i++) {
      if (_categories[i].group.id == id) {
        _categories[i] = _copyOf(_categories[i], group: updated);
      }
    }
    _notify();
  }

  @override
  Future<void> deleteGroup(String id) async {
    final group = _groups.firstWhere((group) => group.id == id);
    if (group.isDefault) throw const GroupCannotBeDeleted.isDefault();
    if (_categories.any((category) => category.group.id == id)) {
      throw const GroupCannotBeDeleted.hasCategories();
    }
    _groups.remove(group);
    _deletedGroups[id] = group;
    _notify();
  }

  @override
  Future<void> restoreGroup(String id) async {
    _groups.add(_deletedGroups.remove(id)!);
    _notify();
  }

  @override
  Future<void> moveGroup(String id, MoveDirection direction) async {
    _move(_groups, _groups.indexWhere((group) => group.id == id), direction);
    _notify();
  }

  // Categorias

  @override
  Future<String> createCategory(CategoryDraft draft) async {
    _checkIsValid(draft.problems().values);
    _checkNameIsFree(draft.name, _categories.map((c) => c.name));
    final id = 'categoria-${_nextId++}';
    _categories.add(
      Category(
        id: id,
        name: draft.name,
        description: draft.description,
        iconName: draft.iconName,
        group: _groups.firstWhere((group) => group.id == draft.groupId),
      ),
    );
    _notify();
    return id;
  }

  @override
  Future<void> updateCategory(String id, CategoryDraft draft) async {
    _checkIsValid(draft.problems().values);
    _checkNameIsFree(
      draft.name,
      _categories.where((c) => c.id != id).map((c) => c.name),
    );
    final index = _categories.indexWhere((category) => category.id == id);
    final old = _categories[index];
    final group = _groups.firstWhere((group) => group.id == draft.groupId);
    if (group.id != old.group.id && old.isManagedByApp) {
      throw const CategoryManagedByApp();
    }
    _categories[index] = _copyOf(
      old,
      name: draft.name,
      description: draft.description,
      iconName: draft.iconName,
      group: group,
    );
    _notify();
  }

  @override
  Future<void> setCategoryArchived(
    String id, {
    required bool isArchived,
  }) async {
    final index = _categories.indexWhere((category) => category.id == id);
    if (isArchived && _categories[index].isManagedByApp) {
      throw const CategoryManagedByApp();
    }
    _categories[index] = _copyOf(_categories[index], isArchived: isArchived);
    _notify();
  }

  @override
  Future<void> moveCategory(String id, MoveDirection direction) async {
    final category = _categories.firstWhere((c) => c.id == id);
    final siblings = [
      for (final c in _categories)
        if (c.group.id == category.group.id) c,
    ];
    final from = siblings.indexOf(category);
    final to = direction == MoveDirection.up ? from - 1 : from + 1;
    if (to < 0 || to >= siblings.length) return;
    final fromIndex = _categories.indexOf(siblings[from]);
    final toIndex = _categories.indexOf(siblings[to]);
    final moved = _categories[fromIndex];
    _categories[fromIndex] = _categories[toIndex];
    _categories[toIndex] = moved;
    _notify();
  }

  // Subcategorias

  @override
  Future<String> createSubcategory(
    String categoryId,
    SubcategoryDraft draft,
  ) async {
    final problem = draft.problem;
    if (problem != null) throw ArgumentError(problem);
    _checkNameIsFree(draft.name, [
      for (final s in _subcategories)
        if (s.categoryId == categoryId) s.name,
    ]);
    final id = 'sub-${_nextId++}';
    _subcategories.add(
      Subcategory(id: id, categoryId: categoryId, name: draft.name),
    );
    _notify();
    return id;
  }

  @override
  Future<void> renameSubcategory(String id, SubcategoryDraft draft) async {
    final index = _subcategories.indexWhere((s) => s.id == id);
    final old = _subcategories[index];
    _checkNameIsFree(draft.name, [
      for (final s in _subcategories)
        if (s.categoryId == old.categoryId && s.id != id) s.name,
    ]);
    _subcategories[index] = Subcategory(
      id: id,
      categoryId: old.categoryId,
      name: draft.name,
      isArchived: old.isArchived,
    );
    _notify();
  }

  @override
  Future<void> setSubcategoryArchived(
    String id, {
    required bool isArchived,
  }) async {
    final index = _subcategories.indexWhere((s) => s.id == id);
    final old = _subcategories[index];
    _subcategories[index] = Subcategory(
      id: id,
      categoryId: old.categoryId,
      name: old.name,
      isArchived: isArchived,
    );
    _notify();
  }

  @override
  Future<void> moveSubcategory(String id, MoveDirection direction) async {
    _move(
      _subcategories,
      _subcategories.indexWhere((s) => s.id == id),
      direction,
    );
    _notify();
  }

  // Apoio

  static void _move<T>(List<T> items, int from, MoveDirection direction) {
    final to = direction == MoveDirection.up ? from - 1 : from + 1;
    if (to < 0 || to >= items.length) return;
    final moved = items.removeAt(from);
    items.insert(to, moved);
  }

  static Category _copyOf(
    Category category, {
    String? name,
    String? description,
    String? iconName,
    CategoryGroup? group,
    bool? isArchived,
  }) => Category(
    id: category.id,
    code: category.code,
    name: name ?? category.name,
    description: description ?? category.description,
    iconName: iconName ?? category.iconName,
    group: group ?? category.group,
    isArchived: isArchived ?? category.isArchived,
  );

  static void _checkIsValid(Iterable<String> problems) {
    if (problems.isNotEmpty) throw ArgumentError(problems.join(' '));
  }

  static void _checkNameIsFree(String name, Iterable<String> used) {
    final wanted = normalizeForSearch(name);
    if (used.any((other) => normalizeForSearch(other) == wanted)) {
      throw NameAlreadyUsed(name);
    }
  }
}
