import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/session/repositories.dart';
import '../../ui/undo_snack_bar.dart';
import 'category_catalog_messages.dart';

/// As mudanças rápidas do cadastro (ordem, arquivar, excluir) que a tela
/// Categorias faz direto da lista. Cada uma avisa quando falha e, nas que
/// dá para voltar atrás, oferece "Desfazer".
class CategoryCatalogActions {
  CategoryCatalogActions(BuildContext context, this._ref)
    : _messenger = ScaffoldMessenger.of(context);

  final WidgetRef _ref;
  final ScaffoldMessengerState _messenger;

  CategoryCatalogRepository get _catalog =>
      _ref.read(categoryCatalogRepositoryProvider);

  Future<void> moveGroup(CategoryGroup group, MoveDirection direction) => _run(
    () => _catalog.moveGroup(group.id, direction),
    fallback: 'Não foi possível mudar a ordem. Tente de novo.',
  );

  Future<void> moveCategory(Category category, MoveDirection direction) => _run(
    () => _catalog.moveCategory(category.id, direction),
    fallback: 'Não foi possível mudar a ordem. Tente de novo.',
  );

  Future<void> moveSubcategory(
    Subcategory subcategory,
    MoveDirection direction,
  ) => _run(
    () => _catalog.moveSubcategory(subcategory.id, direction),
    fallback: 'Não foi possível mudar a ordem. Tente de novo.',
  );

  Future<void> deleteGroup(CategoryGroup group) async {
    final isDone = await _run(
      () => _catalog.deleteGroup(group.id),
      fallback: 'Não foi possível excluir a classificação. Tente de novo.',
    );
    if (!isDone) return;
    showUndoSnackBarOn(
      _messenger,
      message: '${group.name} excluída.',
      onUndo: () => _catalog.restoreGroup(group.id),
    );
  }

  Future<void> setCategoryArchived(
    Category category, {
    required bool isArchived,
  }) async {
    final isDone = await _run(
      () => _catalog.setCategoryArchived(category.id, isArchived: isArchived),
      fallback: 'Não foi possível arquivar a categoria. Tente de novo.',
    );
    if (!isDone || !isArchived) return;
    showUndoSnackBarOn(
      _messenger,
      message: '${category.name} arquivada. Os lançamentos continuam nela.',
      onUndo: () =>
          _catalog.setCategoryArchived(category.id, isArchived: false),
    );
  }

  Future<void> setSubcategoryArchived(
    Subcategory subcategory, {
    required bool isArchived,
  }) async {
    final isDone = await _run(
      () => _catalog.setSubcategoryArchived(
        subcategory.id,
        isArchived: isArchived,
      ),
      fallback: 'Não foi possível arquivar a subcategoria. Tente de novo.',
    );
    if (!isDone || !isArchived) return;
    showUndoSnackBarOn(
      _messenger,
      message: '${subcategory.name} arquivada.',
      onUndo: () =>
          _catalog.setSubcategoryArchived(subcategory.id, isArchived: false),
    );
  }

  /// `true` se a mudança foi feita; se não, mostra o motivo.
  Future<bool> _run(
    Future<void> Function() change, {
    required String fallback,
  }) async {
    try {
      await change();
      return true;
    } on Object catch (error) {
      _messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(catalogFailureMessage(error, fallback: fallback)),
          ),
        );
      return false;
    }
  }
}
