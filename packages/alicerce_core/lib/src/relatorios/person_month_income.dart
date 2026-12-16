import '../shared/money.dart';
import '../shared/month.dart';

/// Quanto entrou num mês nas categorias de **entrada** (renda) com o titular
/// do lançamento, somado no banco. Estornos de renda descontam.
/// Transferências entre contas e pagamentos de fatura não entram.
final class PersonMonthIncome {
  const PersonMonthIncome({
    required this.month,
    required this.personId,
    required this.income,
  });

  final Month month;

  /// `null` = lançamentos de renda sem titular.
  final String? personId;

  final Money income;
}
