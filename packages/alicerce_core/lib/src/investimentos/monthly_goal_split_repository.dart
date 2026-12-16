import '../shared/money.dart';
import 'investment_goal.dart';

/// Quanto da meta de investimento mensal vai para cada objetivo (INV-07).
abstract interface class MonthlyGoalSplitRepository {
  /// O que cada objetivo recebe; objetivo sem valor não aparece. Emite de
  /// novo a cada mudança.
  Stream<Map<InvestmentGoal, Money>> watchShares();

  /// Troca a divisão inteira: objetivo ausente de [shares] volta a zero.
  ///
  /// Lança [ArgumentError] se a soma passar da meta mensal da família ou se
  /// houver valor negativo ou objetivo "Não alocado"
  /// ([MonthlyGoalSplit.problem]).
  Future<void> saveShares(Map<InvestmentGoal, Money> shares);
}
