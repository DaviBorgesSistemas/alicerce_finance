/// Subcategoria: um detalhe de uma categoria ("Água", "Energia" e
/// "Condomínio" dentro de "Casa"). É opcional no lançamento (ADR 0010) e pode
/// ter meta própria no plano (ADR 0013).
final class Subcategory {
  const Subcategory({
    required this.id,
    required this.categoryId,
    required this.name,
    this.isArchived = false,
  });

  final String id;
  final String categoryId;
  final String name;

  /// Arquivada: some do seletor do lançamento, mas os lançamentos antigos
  /// continuam mostrando o nome dela.
  final bool isArchived;
}
