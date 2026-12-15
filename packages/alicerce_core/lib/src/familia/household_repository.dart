/// Leitura e gravação das preferências da família (`households`).
abstract interface class HouseholdRepository {
  /// Quantos meses de custos essenciais a reserva de emergência deve cobrir.
  /// Emite de novo a cada mudança.
  Stream<int> watchEmergencyMonths();

  /// Grava o número de meses da reserva de emergência.
  ///
  /// Lança [ArgumentError] se [months] estiver fora do limite
  /// (`EmergencyReserve.monthsProblem`).
  Future<void> saveEmergencyMonths(int months);
}
