import '../shared/money.dart';
import '../shared/month.dart';
import 'budget_entry.dart';

/// Plano de gastos da família: versões da média e da meta por categoria e o
/// quanto foi gasto em cada uma.
abstract interface class BudgetRepository {
  /// Todas as versões gravadas (não excluídas). Emite de novo a cada
  /// mudança.
  Stream<List<BudgetEntry>> watchEntries();

  /// Quanto saiu em cada categoria nos lançamentos de [from] até [to]
  /// (inclusive), pela data do lançamento: saídas positivas, estornos
  /// descontados. Só categorias com lançamentos aparecem. A soma é feita no
  /// banco.
  Stream<Map<String, Money>> watchSpending({
    required Month from,
    required Month to,
  });

  /// Grava as médias e metas como a versão de [month]: troca a versão desse
  /// mês, se houver, ou cria uma. Tudo numa só transação.
  ///
  /// Lança [ArgumentError] se algum rascunho tiver problemas.
  Future<void> save(Month month, Iterable<CategoryBudgetDraft> drafts);
}
