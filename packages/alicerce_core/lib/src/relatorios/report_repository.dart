import '../shared/month.dart';
import 'category_month_total.dart';
import 'person_month_income.dart';
import 'tag_total.dart';

/// Somas dos lançamentos para a tela Relatórios, feitas no banco. Os
/// lançamentos excluídos, as transferências entre contas e os pagamentos
/// de fatura ficam de fora. Os meses são os da data do lançamento (a
/// compra no cartão conta no dia da compra, como no Plano).
abstract interface class ReportRepository {
  /// Os anos (da data do lançamento) que têm algum lançamento, do mais novo
  /// ao mais antigo. Emite de novo a cada mudança.
  Stream<List<int>> watchYearsWithTransactions();

  /// Entradas e saídas por mês e por categoria, de [from] até [to]
  /// (inclusive). Só aparecem pares (mês, categoria) com lançamentos.
  /// Emite de novo a cada mudança.
  Stream<List<CategoryMonthTotal>> watchCategoryTotals({
    required Month from,
    required Month to,
  });

  /// A renda (categorias de entrada) de cada mês e de cada titular, de [from]
  /// até [to] (inclusive). Só aparecem pares (mês, titular) com lançamentos
  /// de renda. Emite de novo a cada mudança.
  Stream<List<PersonMonthIncome>> watchIncomeByPerson({
    required Month from,
    required Month to,
  });

  /// Entradas, saídas e número de lançamentos por tag, de [from] até [to]
  /// (inclusive), da tag com mais saídas para a com menos (empate pelo
  /// nome). Um lançamento com duas tags conta nas duas. Emite de novo a
  /// cada mudança.
  Stream<List<TagTotal>> watchTagTotals({
    required Month from,
    required Month to,
  });
}
