import '../shared/month.dart';
import 'budget_values.dart';

/// Uma versão da média e da meta de uma subcategoria, valendo a partir de
/// [effectiveMonth] (ADR 0013). Funciona como a [BudgetEntry] da categoria.
final class SubcategoryBudgetEntry {
  const SubcategoryBudgetEntry({
    required this.subcategoryId,
    required this.effectiveMonth,
    required this.values,
  });

  final String subcategoryId;
  final Month effectiveMonth;
  final BudgetValues values;
}

/// Média e meta novas de uma subcategoria, para gravar.
final class SubcategoryBudgetDraft {
  const SubcategoryBudgetDraft({
    required this.subcategoryId,
    required this.values,
  });

  final String subcategoryId;
  final BudgetValues values;

  /// O que impede de gravar, em mensagens prontas para a tela; vazio se
  /// estiver tudo certo.
  List<String> problems() => [
    if (values.average.isNegative) 'A média não pode ser negativa.',
    if (values.goal.isNegative) 'A meta não pode ser negativa.',
  ];
}
