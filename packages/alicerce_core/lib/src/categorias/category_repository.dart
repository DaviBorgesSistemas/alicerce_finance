import 'category.dart';

/// Leitura das categorias da família.
abstract interface class CategoryRepository {
  /// Categorias não excluídas (inclusive as arquivadas), na ordem das
  /// classificações e, dentro delas, na ordem do cadastro. Emite de novo a
  /// cada mudança.
  Stream<List<Category>> watchAll();
}
