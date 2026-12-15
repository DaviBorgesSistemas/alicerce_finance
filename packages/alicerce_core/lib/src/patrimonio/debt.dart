import '../shared/money.dart';
import 'debt_draft.dart';
import 'debt_type.dart';

/// Um financiamento ou uma dívida da família.
final class Debt {
  const Debt({
    required this.id,
    required this.type,
    required this.name,
    required this.institution,
    required this.balance,
    required this.installment,
    this.remainingInstallments,
    this.dueDay,
  });

  final String id;
  final DebtType type;

  /// "Financiamento do carro".
  final String name;

  /// Quem emprestou; vazio = não informado.
  final String institution;

  /// Saldo devedor: quanto falta pagar.
  final Money balance;
  final Money installment;
  final int? remainingInstallments;

  /// Dia do mês em que a parcela vence; `null` = não informado.
  final int? dueDay;

  /// O saldo devedor ainda não foi informado (PAT-04): o patrimônio líquido
  /// fica maior do que é de verdade.
  bool get isMissingBalance => balance.isZero;

  /// A parcela aparece na Agenda: precisa de valor e de dia de vencimento.
  bool get isInAgenda => dueDay != null && installment.isPositive;

  /// Os dados editáveis, para abrir o formulário de edição.
  DebtDraft toDraft() => DebtDraft(
    name: name,
    type: type,
    institution: institution,
    balance: balance,
    installment: installment,
    remainingInstallments: remainingInstallments,
    dueDay: dueDay,
  );
}
