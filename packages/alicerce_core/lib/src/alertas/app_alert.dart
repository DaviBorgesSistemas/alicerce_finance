import '../shared/money.dart';
import '../shared/month.dart';
import '../shared/stored_date.dart';

/// Quão urgente é o alerta. Só `warning` e `critical` entram na contagem do
/// sino; `info` fica só na lista.
enum AlertSeverity { info, warning, critical }

/// Um aviso para a família: algo que pede atenção agora. Traz só os dados;
/// a tela escreve a frase e decide para onde o clique leva.
sealed class AppAlert {
  const AppAlert();

  /// Identifica este aviso no tempo ("a fatura do Nubank de janeiro"). O
  /// Windows só é avisado uma vez por [key]; o sino mostra enquanto o alerta
  /// existir.
  String get key;

  AlertSeverity get severity;

  /// Também vai para o Centro de Notificações do Windows? Os avisos longe
  /// do prazo ficam só no sino.
  bool get notifiesSystem;
}

/// Quantos dias à frente o sino olha vencimentos e renovações.
const alertLookAheadDays = 7;

/// Vencimento de fatura e de parcela vão para o Windows a partir de quantos
/// dias de antecedência.
const systemNoticeDaysBeforeDue = 3;

/// Lançamentos do mês sem categoria: ficam fora das metas e dos relatórios.
final class UncategorizedTransactionsAlert extends AppAlert {
  const UncategorizedTransactionsAlert({
    required this.count,
    required this.today,
  });

  final int count;
  final DateTime today;

  @override
  String get key => 'uncategorized:${toStoredDate(today)}';

  @override
  AlertSeverity get severity => AlertSeverity.warning;

  @override
  bool get notifiesSystem => true;
}

/// Uma categoria de gasto passou da meta do mês.
final class GoalExceededAlert extends AppAlert {
  const GoalExceededAlert({
    required this.month,
    required this.categoryId,
    required this.categoryName,
    required this.excess,
  });

  final Month month;
  final String categoryId;
  final String categoryName;

  /// Quanto passou da meta, positivo.
  final Money excess;

  @override
  String get key => 'goal:$month:$categoryId';

  @override
  AlertSeverity get severity => AlertSeverity.critical;

  @override
  bool get notifiesSystem => true;
}

/// Fatura fechada com valor a pagar, vencendo nos próximos dias ou atrasada.
final class StatementDueAlert extends AppAlert {
  const StatementDueAlert({
    required this.cardId,
    required this.cardName,
    required this.statementMonth,
    required this.dueDate,
    required this.remaining,
    required this.daysUntilDue,
    required this.today,
  });

  final String cardId;

  /// "Nubank Platinum •••• 7772".
  final String cardName;
  final Month statementMonth;
  final DateTime dueDate;
  final Money remaining;

  /// Negativo quando a fatura já venceu.
  final int daysUntilDue;
  final DateTime today;

  bool get isOverdue => daysUntilDue < 0;

  /// Fatura atrasada avisa de novo a cada dia, até ser paga.
  @override
  String get key => isOverdue
      ? 'statement-overdue:$cardId:$statementMonth:${toStoredDate(today)}'
      : 'statement-due:$cardId:$statementMonth';

  @override
  AlertSeverity get severity =>
      isOverdue ? AlertSeverity.critical : AlertSeverity.warning;

  @override
  bool get notifiesSystem => daysUntilDue <= systemNoticeDaysBeforeDue;
}

/// Parcela de financiamento ou dívida vencendo nos próximos dias.
final class InstallmentDueAlert extends AppAlert {
  const InstallmentDueAlert({
    required this.debtId,
    required this.debtName,
    required this.dueDate,
    required this.amount,
    required this.daysUntilDue,
  });

  final String debtId;
  final String debtName;
  final DateTime dueDate;
  final Money amount;
  final int daysUntilDue;

  @override
  String get key => 'installment:$debtId:${toStoredDate(dueDate)}';

  @override
  AlertSeverity get severity => AlertSeverity.warning;

  @override
  bool get notifiesSystem => daysUntilDue <= systemNoticeDaysBeforeDue;
}

/// Apólice de seguro renovando nos próximos dias.
final class PolicyRenewalAlert extends AppAlert {
  const PolicyRenewalAlert({
    required this.policyId,
    required this.policyName,
    required this.renewalDate,
    required this.daysUntilRenewal,
  });

  final String policyId;

  /// "Seguro Vida · Porto".
  final String policyName;
  final DateTime renewalDate;
  final int daysUntilRenewal;

  @override
  String get key => 'renewal:$policyId:${toStoredDate(renewalDate)}';

  @override
  AlertSeverity get severity => AlertSeverity.warning;

  @override
  bool get notifiesSystem => true;
}

/// Mais de 80% do limite do cartão em uso.
final class CardLimitAlert extends AppAlert {
  const CardLimitAlert({
    required this.cardId,
    required this.cardName,
    required this.usedPercent,
    required this.month,
  });

  final String cardId;
  final String cardName;
  final int usedPercent;
  final Month month;

  @override
  String get key => 'card-limit:$cardId:$month';

  @override
  AlertSeverity get severity => AlertSeverity.critical;

  @override
  bool get notifiesSystem => true;
}

/// Contas com o saldo informado há muito tempo (ou nunca informado).
final class StaleBalancesAlert extends AppAlert {
  const StaleBalancesAlert({required this.count, required this.today});

  final int count;
  final DateTime today;

  @override
  String get key => 'stale-balances:${toStoredDate(today)}';

  @override
  AlertSeverity get severity => AlertSeverity.info;

  @override
  bool get notifiesSystem => false;
}
