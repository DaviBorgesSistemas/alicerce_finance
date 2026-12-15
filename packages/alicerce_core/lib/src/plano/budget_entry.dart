import '../shared/month.dart';
import 'budget_values.dart';

/// Uma versão da média e da meta de uma categoria, valendo a partir de
/// [effectiveMonth] até a próxima versão da mesma categoria (ADR 0012).
final class BudgetEntry {
  const BudgetEntry({
    required this.categoryId,
    required this.effectiveMonth,
    required this.values,
  });

  final String categoryId;
  final Month effectiveMonth;
  final BudgetValues values;
}

/// Média e meta novas de uma categoria, para gravar.
final class CategoryBudgetDraft {
  const CategoryBudgetDraft({required this.categoryId, required this.values});

  final String categoryId;
  final BudgetValues values;

  /// O que impede de gravar, em mensagens prontas para a tela; vazio se
  /// estiver tudo certo.
  List<String> problems() => [
    if (values.average.isNegative) 'A média não pode ser negativa.',
    if (values.goal.isNegative) 'A meta não pode ser negativa.',
  ];
}
