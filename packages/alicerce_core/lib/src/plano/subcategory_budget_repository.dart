import '../shared/money.dart';
import '../shared/month.dart';
import 'subcategory_budget.dart';

/// Média e meta por subcategoria (PLA-14, ADR 0013). Cada gravação mantém a
/// linha da categoria (no `BudgetRepository`) igual à soma das subcategorias.
abstract interface class SubcategoryBudgetRepository {
  /// Todas as versões gravadas (não excluídas). Emite de novo a cada
  /// mudança.
  Stream<List<SubcategoryBudgetEntry>> watchEntries();

  /// Quanto saiu em cada subcategoria nos lançamentos de [from] até [to]
  /// (inclusive), pela data do lançamento: saídas positivas, estornos
  /// descontados. Só subcategorias com lançamentos aparecem.
  Stream<Map<String, Money>> watchSpending({
    required Month from,
    required Month to,
  });

  /// Grava as médias e metas das subcategorias de [categoryId] como a
  /// versão de [month] e põe na categoria, na mesma transação, a soma de
  /// todas as subcategorias dela que valem nesse mês (as que não estão em
  /// [drafts] entram com o valor atual).
  ///
  /// Zerar todas as subcategorias tira a categoria do plano.
  ///
  /// Lança [ArgumentError] se algum rascunho tiver problemas ou se alguma
  /// subcategoria não for de [categoryId].
  Future<void> save(
    Month month, {
    required String categoryId,
    required Iterable<SubcategoryBudgetDraft> drafts,
  });
}
