/// Classificação: grupo de categorias com um tipo (glossário). Ex.:
/// "Despesas obrigatórias", do tipo saída.
final class CategoryGroup {
  const CategoryGroup({
    required this.id,
    required this.name,
    required this.kind,
    required this.colorHex,
    this.code,
  });

  final String id;

  /// Código estável das classificações padrão (`obrig`, `neutra`...);
  /// `null` nas criadas pela família.
  final String? code;
  final String name;
  final CategoryGroupKind kind;

  /// Cor da classificação, `#rrggbb`.
  final String colorHex;
}

/// Diz como os lançamentos da classificação contam nos totais.
enum CategoryGroupKind {
  income,
  expense,

  /// Nem entrada nem saída: pagamento de fatura, transferência, resgate.
  /// Fica fora dos totais do mês.
  neutral,
  investment,
}

/// Categoria de lançamento ("Mercado", "Casa"), sempre dentro de uma
/// classificação.
final class Category {
  const Category({
    required this.id,
    required this.name,
    required this.group,
    this.code,
    this.description = '',
    this.iconName = 'box',
    this.isArchived = false,
  });

  final String id;

  /// Código estável das categorias padrão (`mercado`, `transf`...).
  final String? code;
  final String name;

  /// O que entra nela: "Água, energia, gás, internet".
  final String description;

  /// Nome do ícone (`categories.icon`), traduzido pelo app.
  final String iconName;
  final CategoryGroup group;

  /// Arquivada: some do seletor, mas os lançamentos antigos continuam
  /// mostrando o nome dela.
  final bool isArchived;

  bool get isNeutral => group.kind == CategoryGroupKind.neutral;
}

/// Códigos das categorias padrão usadas pelas regras do app
/// (`docs/banco/categorias-padrao.json`).
abstract final class DefaultCategoryCodes {
  /// "Transferência entre contas", da classificação neutra.
  static const transfer = 'transf';

  /// "Pagamento fatura de cartão", da classificação neutra.
  static const statementPayment = 'fatura';

  /// "Aplicação em investimentos", da classificação Investimentos: o aporte
  /// conta como gasto no plano.
  static const investmentContribution = 'aplicacao';

  /// "Resgate de investimentos", da classificação neutra.
  static const investmentWithdrawal = 'resgate';
}
