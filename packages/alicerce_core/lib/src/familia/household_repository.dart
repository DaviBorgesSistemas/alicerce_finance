import '../shared/money.dart';
import 'family_draft.dart';

/// Leitura e gravação das preferências da família (`households`).
abstract interface class HouseholdRepository {
  /// Como a família é chamada (usado na saudação do Início e no menu).
  /// Emite de novo a cada mudança.
  Stream<String> watchName();

  /// Troca o nome da família. Lança [ArgumentError] se estiver em branco
  /// ([FamilyDraft.householdNameProblem]).
  Future<void> saveName(String name);

  /// Quantos meses de custos essenciais a reserva de emergência deve cobrir.
  /// Emite de novo a cada mudança.
  Stream<int> watchEmergencyMonths();

  /// Grava o número de meses da reserva de emergência.
  ///
  /// Lança [ArgumentError] se [months] estiver fora do limite
  /// (`EmergencyReserve.monthsProblem`).
  Future<void> saveEmergencyMonths(int months);

  /// Quanto a família quer investir por mês; zero = sem meta. Emite de novo
  /// a cada mudança.
  Stream<Money> watchMonthlyInvestmentGoal();

  /// Grava a meta de investimento mensal. Lança [ArgumentError] se negativa.
  Future<void> saveMonthlyInvestmentGoal(Money goal);
}
