import 'package:alicerce_core/alicerce_core.dart';

import '../../ui/format/formatters.dart';

/// Os textos de um evento da agenda, iguais em todas as listas (Agenda e
/// Início).
abstract final class AgendaEventTexts {
  /// "Fatura Nubank Platinum •••• 7772", "Vivo Fibra".
  static String title(AgendaEvent event) => switch (event) {
    StatementDueEvent(:final card) => 'Fatura ${_cardName(card)}',
    StatementClosingEvent(:final card) => 'Fechamento ${_cardName(card)}',
    ExpectedTransactionEvent(:final expected) => expected.title,
    DebtInstallmentEvent(:final debt) => 'Parcela · ${debt.name}',
    PolicyRenewalEvent(:final policy) =>
      'Renovação de seguro ${policy.type.label} · ${policy.insurer}',
  };

  /// O tipo do evento: "Vencimento de fatura", "Recorrência prevista".
  static String kind(AgendaEvent event) => switch (event) {
    StatementDueEvent() => 'Vencimento de fatura',
    StatementClosingEvent() => 'Fechamento de fatura',
    ExpectedTransactionEvent() => 'Recorrência prevista',
    DebtInstallmentEvent(:final debt) => switch (debt.type) {
      DebtType.financing => 'Parcela de financiamento',
      DebtType.loan => 'Parcela de empréstimo',
    },
    PolicyRenewalEvent() => 'Renovação de seguro',
  };

  /// Detalhe depois do tipo; [meansLabel] é o nome da conta ou do cartão
  /// do previsto. `null` = sem detalhe.
  static String? note(AgendaEvent event, {String? meansLabel}) =>
      switch (event) {
        StatementDueEvent(:final isOverdue) when isOverdue => 'atrasada',
        StatementDueEvent(:final statement)
            when statement.status == StatementStatus.open =>
          'fatura ainda aberta',
        StatementDueEvent() => 'fatura fechada',
        StatementClosingEvent() => null,
        ExpectedTransactionEvent() => [
          'média dos 2 últimos meses',
          ?meansLabel,
        ].join(' · '),
        DebtInstallmentEvent(:final debt) => _installmentNote(debt),
        PolicyRenewalEvent(:final policy) => _renewalNote(policy),
      };

  /// Quando, a partir de hoje: "hoje", "amanhã", "em 5 dias", "venceu há
  /// 3 dias".
  static String whenFrom(DateTime date, DateTime today) {
    final days = DateTime.utc(
      date.year,
      date.month,
      date.day,
    ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
    if (days == 0) return 'hoje';
    if (days == 1) return 'amanhã';
    if (days > 1) return 'em $days dias';
    if (days == -1) return 'ontem';
    return 'há ${-days} dias';
  }

  /// Tudo o que a linha diz, para leitores de tela.
  static String describe(
    AgendaEvent event, {
    required DateTime today,
    String? meansLabel,
  }) {
    final amount = event.amount;
    return [
      title(event),
      kind(event),
      ?note(event, meansLabel: meansLabel),
      '${Formatters.date(event.date)}, ${whenFrom(event.date, today)}',
      if (amount != null) Formatters.money(amount),
    ].join(', ');
  }

  /// "Banco do Brasil · 36 parcelas restantes"; `null` sem nenhum dos dois.
  static String? _installmentNote(Debt debt) {
    final remaining = debt.remainingInstallments;
    final parts = [
      if (debt.institution.isNotEmpty) debt.institution,
      if (remaining != null && remaining > 0)
        Formatters.count(remaining, 'parcela restante', 'parcelas restantes'),
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  /// "Capital R$ 500.000,00 · prêmio R$ 189,00/mês"; sem valores, sem nota.
  static String? _renewalNote(InsurancePolicy policy) {
    final parts = [
      if (policy.coverage.isPositive)
        'capital ${Formatters.money(policy.coverage)}',
      if (policy.premium.isPositive)
        'prêmio ${Formatters.money(policy.premium)}/mês',
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  static String _cardName(CreditCard card) =>
      '${card.name} •••• ${card.lastFourDigits}';
}
