import 'category.dart';
import 'category_catalog_failure.dart';
import 'category_draft.dart';
import 'category_group_draft.dart';
import 'category_usage.dart';
import 'subcategory.dart';
import 'subcategory_draft.dart';

/// Para que lado mover um item na ordem do cadastro.
enum MoveDirection { up, down }

/// Cadastro de classificações, categorias e subcategorias da família: o que
/// a tela Categorias lê e grava. A leitura para os seletores continua no
/// [CategoryRepository].
///
/// As gravações lançam [ArgumentError] se o rascunho tiver problemas,
/// [CategoryCatalogFailure] se a regra do cadastro impedir e [StateError]
/// se o item não existir.
abstract interface class CategoryCatalogRepository {
  /// Classificações não excluídas (inclusive vazias), na ordem do cadastro.
  /// Emite de novo a cada mudança.
  Stream<List<CategoryGroup>> watchGroups();

  /// Subcategorias não excluídas (inclusive as arquivadas), na ordem das
  /// categorias e, dentro de cada uma, na ordem do cadastro.
  Stream<List<Subcategory>> watchSubcategories();

  /// Quantos lançamentos usam cada categoria e subcategoria.
  Stream<CategoryUsage> watchUsage();

  /// Cria a classificação, no fim da lista, e devolve o id.
  Future<String> createGroup(CategoryGroupDraft draft);

  /// Muda nome e cor. O tipo ([CategoryGroupDraft.kind]) não muda.
  Future<void> updateGroup(String id, CategoryGroupDraft draft);

  /// Exclusão lógica de uma classificação criada pela família e sem
  /// categorias.
  Future<void> deleteGroup(String id);

  /// Desfaz [deleteGroup].
  Future<void> restoreGroup(String id);

  Future<void> moveGroup(String id, MoveDirection direction);

  /// Cria a categoria, no fim da classificação, e devolve o id.
  Future<String> createCategory(CategoryDraft draft);

  /// Muda nome, descrição, ícone e classificação (os lançamentos vão junto).
  Future<void> updateCategory(String id, CategoryDraft draft);

  /// Arquiva ou desarquiva a categoria.
  Future<void> setCategoryArchived(String id, {required bool isArchived});

  /// Move a categoria uma posição dentro da classificação.
  Future<void> moveCategory(String id, MoveDirection direction);

  /// Cria a subcategoria, no fim da categoria, e devolve o id.
  Future<String> createSubcategory(String categoryId, SubcategoryDraft draft);

  Future<void> renameSubcategory(String id, SubcategoryDraft draft);

  Future<void> setSubcategoryArchived(String id, {required bool isArchived});

  Future<void> moveSubcategory(String id, MoveDirection direction);
}
