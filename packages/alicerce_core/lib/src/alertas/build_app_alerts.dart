import '../agenda/agenda.dart';
import '../agenda/agenda_event.dart';
import '../categorias/category.dart';
import '../contas/account.dart';
import '../contas/card_statement.dart';
import '../contas/card_usage.dart';
import '../plano/category_goal.dart';
import '../shared/month.dart';
import '../shared/stored_date.dart';
import 'app_alert.dart';

/// Reúne os alertas de hoje, dos mais urgentes para os menos.
///
/// - [uncategorizedThisMonth]: lançamentos do mês atual sem categoria;
/// - [monthGoals]: as metas do mês atual (só as de gasto contam);
/// - [agenda]: de onde saem faturas, parcelas e renovações dos próximos
///   [alertLookAheadDays] dias; fatura ainda aberta não entra, porque o valor
///   dela ainda muda;
/// - [cardUsages]: situação de cada cartão (limite em uso);
/// - [accounts]: para achar os saldos desatualizados.
///
/// ```dart
/// final alerts = buildAppAlerts(
///   today: DateTime(2026, 12, 16),
///   uncategorizedThisMonth: 3,
///   monthGoals: goals,
///   agenda: agenda,
///   cardUsages: usages,
///   accounts: accounts,
/// );
/// ```
List<AppAlert> buildAppAlerts({
  required DateTime today,
  required int uncategorizedThisMonth,
  required List<CategoryGoal> monthGoals,
  required Agenda agenda,
  required List<CardUsage> cardUsages,
  required List<Account> accounts,
}) {
  final day = dateOnly(today);
  final month = Month.of(day);
  final staleBalances = accounts
      .where((account) => account.isBalanceStale(day))
      .length;

  final alerts = <AppAlert>[
    if (uncategorizedThisMonth > 0)
      UncategorizedTransactionsAlert(count: uncategorizedThisMonth, today: day),
    for (final goal in monthGoals)
      if (goal.category.group.kind == CategoryGroupKind.expense &&
          goal.status == GoalStatus.overGoal)
        GoalExceededAlert(
          month: month,
          categoryId: goal.category.id,
          categoryName: goal.category.name,
          excess: goal.excess,
        ),
    for (final usage in cardUsages)
      if (usage.level == LimitUsageLevel.critical)
        CardLimitAlert(
          cardId: usage.card.id,
          cardName: '${usage.card.name} •••• ${usage.card.lastFourDigits}',
          usedPercent: usage.usedPercent,
          month: month,
        ),
    for (final event in agenda.upcoming(days: alertLookAheadDays))
      ?_deadlineAlert(event, day),
    if (staleBalances > 0) StaleBalancesAlert(count: staleBalances, today: day),
  ];

  return [
    for (final severity in AlertSeverity.values.reversed)
      ...alerts.where((alert) => alert.severity == severity),
  ];
}

AppAlert? _deadlineAlert(AgendaEvent event, DateTime today) {
  final daysUntil = _daysBetween(today, event.date);
  return switch (event) {
    StatementDueEvent(:final card, :final statement)
        when statement.status != StatementStatus.open =>
      StatementDueAlert(
        cardId: card.id,
        cardName: '${card.name} •••• ${card.lastFourDigits}',
        statementMonth: statement.cycle.month,
        dueDate: event.date,
        remaining: statement.remaining,
        daysUntilDue: daysUntil,
        today: today,
      ),
    DebtInstallmentEvent(:final debt) => InstallmentDueAlert(
      debtId: debt.id,
      debtName: debt.name,
      dueDate: event.date,
      amount: debt.installment,
      daysUntilDue: daysUntil,
    ),
    PolicyRenewalEvent(:final policy) => PolicyRenewalAlert(
      policyId: policy.id,
      policyName: 'Seguro ${policy.type.label} · ${policy.insurer}',
      renewalDate: event.date,
      daysUntilRenewal: daysUntil,
    ),
    // Fatura ainda aberta, fechamento e previstos não pedem ação agora.
    StatementDueEvent() ||
    StatementClosingEvent() ||
    ExpectedTransactionEvent() => null,
  };
}

int _daysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;
