/// Por que uma mudança no cadastro de categorias não pôde ser feita. A
/// [message] já está pronta para mostrar ao usuário.
sealed class CategoryCatalogFailure implements Exception {
  const CategoryCatalogFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Já existe outra classificação, categoria ou subcategoria com este nome no
/// mesmo lugar (sem diferenciar acento nem maiúsculas).
final class NameAlreadyUsed extends CategoryCatalogFailure {
  NameAlreadyUsed(String name)
    : super('Já existe "$name" neste lugar. Escolha outro nome.');
}

/// A categoria é usada pelo próprio app (transferência, pagamento de fatura,
/// aplicação e resgate de investimentos): mudá-la quebraria essas telas.
final class CategoryManagedByApp extends CategoryCatalogFailure {
  const CategoryManagedByApp()
    : super(
        'O Alicerce usa esta categoria nas transferências, faturas e '
        'investimentos. Ela não pode mudar de classificação nem ser '
        'arquivada.',
      );
}

/// A classificação não pode ser excluída porque ainda tem categorias, ou
/// porque é uma das padrão.
final class GroupCannotBeDeleted extends CategoryCatalogFailure {
  const GroupCannotBeDeleted.hasCategories()
    : super(
        'Esta classificação ainda tem categorias. Mova ou arquive as '
        'categorias antes de excluí-la.',
      );

  const GroupCannotBeDeleted.isDefault()
    : super('As classificações padrão do Alicerce não podem ser excluídas.');
}

/// A classificação de destino não recebe categorias (a neutra é só do app).
final class GroupDoesNotAcceptCategories extends CategoryCatalogFailure {
  const GroupDoesNotAcceptCategories()
    : super(
        'A classificação neutra é usada pelo app e não recebe categorias '
        'novas. Escolha outra classificação.',
      );
}
