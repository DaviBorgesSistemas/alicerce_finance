import '../shared/money.dart';
import 'plan_summary.dart';

/// Reserva de emergência ideal (PLA-05): quantos meses de custos essenciais
/// a família quer ter guardados, pelo estilo de vida de hoje (as médias do
/// plano).
///
/// ```dart
/// final reserve = EmergencyReserve.of(summary, months: 6);
/// reserve.target; // 6 × custo essencial mensal
/// ```
final class EmergencyReserve {
  const EmergencyReserve({
    required this.months,
    required this.essentialMonthlyCost,
  });

  /// Soma as médias das classificações essenciais do [summary].
  factory EmergencyReserve.of(PlanSummary summary, {required int months}) =>
      EmergencyReserve(
        months: months,
        essentialMonthlyCost: Money.sum([
          for (final groupBudget in summary.groups)
            if (essentialGroupCodes.contains(groupBudget.group.code))
              groupBudget.values.average,
        ]),
      );

  /// Valor de uma família nova (`households.emergency_months`).
  static const defaultMonths = 6;
  static const minMonths = 1;

  /// O mesmo limite do banco (`CHECK (emergency_months BETWEEN 1 AND 36)`).
  static const maxMonths = 36;

  /// Classificações padrão que a família não consegue cortar numa
  /// emergência: despesas obrigatórias, financiamentos, dívidas e dízimo
  /// (regra do protótipo). As classificações criadas pela família não têm
  /// código e ficam de fora.
  static const essentialGroupCodes = {'obrig', 'financ', 'dividas', 'dizimo'};

  /// Quantos meses de custos essenciais guardar.
  final int months;

  /// Média mensal das classificações essenciais.
  final Money essentialMonthlyCost;

  /// O valor ideal da reserva: [months] × [essentialMonthlyCost].
  Money get target => essentialMonthlyCost * months;

  /// Sem médias nas classificações essenciais, não há o que calcular.
  bool get hasEssentialCosts => essentialMonthlyCost.isPositive;

  /// O problema com o número de meses informado, pronto para a tela, ou
  /// `null` se ele vale.
  static String? monthsProblem(int? months) {
    if (months == null) return 'Informe quantos meses.';
    if (months < minMonths || months > maxMonths) {
      return 'Use de $minMonths a $maxMonths meses.';
    }
    return null;
  }
}
