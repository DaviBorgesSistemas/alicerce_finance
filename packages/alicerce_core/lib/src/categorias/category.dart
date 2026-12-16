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

  /// Vem com o Alicerce (tem [code]); as da família não têm.
  bool get isDefault => code != null;

  /// Só a classificação neutra é reservada ao app: transferências, faturas e
  /// resgates não se misturam com categorias da família.
  bool get acceptsFamilyCategories => kind != CategoryGroupKind.neutral;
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

  /// O app depende desta categoria (transferência, pagamento de fatura,
  /// aplicação e resgate): ela não muda de classificação nem é arquivada.
  bool get isManagedByApp => DefaultCategoryCodes.managedByApp.contains(code);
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

  /// As que o app usa sozinho e que a família não pode tirar do lugar.
  static const managedByApp = {
    transfer,
    statementPayment,
    investmentContribution,
    investmentWithdrawal,
  };
}
