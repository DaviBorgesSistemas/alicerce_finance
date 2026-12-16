import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ui/format/formatters.dart';
import '../agenda/agenda_event_texts.dart';

/// Os textos e o ícone de cada alerta: o sino mostra a frase completa, com
/// valores; o aviso do Windows fica sem valores, porque o Centro de
/// Notificações guarda o histórico e aparece para quem estiver perto da tela.
abstract final class AlertTexts {
  /// Frase do sino.
  static String message(AppAlert alert, {required DateTime today}) =>
      switch (alert) {
        UncategorizedTransactionsAlert(:final count) =>
          '${Formatters.count(count, 'lançamento', 'lançamentos')} sem '
              'categoria neste mês',
        GoalExceededAlert(:final categoryName, :final excess) =>
          '$categoryName passou ${Formatters.money(excess)} da meta do mês',
        StatementDueAlert() => _statementMessage(alert, today),
        InstallmentDueAlert(:final debtName, :final dueDate, :final amount) =>
          'Parcela · $debtName vence '
              '${AgendaEventTexts.whenFrom(dueDate, today)} · '
              '${Formatters.money(amount)}',
        PolicyRenewalAlert(:final policyName, :final renewalDate) =>
          '$policyName renova ${AgendaEventTexts.whenFrom(renewalDate, today)}',
        CardLimitAlert(:final cardName, :final usedPercent) =>
          '$cardName usou $usedPercent% do limite',
        StaleBalancesAlert(:final count) =>
          '${Formatters.count(count, 'conta', 'contas')} sem atualização de '
              'saldo há mais de 30 dias',
      };

  /// Título do aviso do Windows.
  static String systemTitle(AppAlert alert) => switch (alert) {
    UncategorizedTransactionsAlert() => 'Lançamentos sem categoria',
    GoalExceededAlert() => 'Meta estourada',
    StatementDueAlert(:final isOverdue) =>
      isOverdue ? 'Fatura atrasada' : 'Fatura vencendo',
    InstallmentDueAlert() => 'Parcela vencendo',
    PolicyRenewalAlert() => 'Seguro renovando',
    CardLimitAlert() => 'Cartão perto do limite',
    StaleBalancesAlert() => 'Saldos desatualizados',
  };

  /// Corpo do aviso do Windows, sem valores em reais.
  static String systemBody(
    AppAlert alert, {
    required DateTime today,
  }) => switch (alert) {
    UncategorizedTransactionsAlert(:final count) =>
      '${Formatters.count(count, 'lançamento', 'lançamentos')} sem '
          'categoria neste mês. Categorize para as metas contarem.',
    GoalExceededAlert(:final categoryName) =>
      'Os gastos com $categoryName passaram da meta do mês.',
    StatementDueAlert() => _statementMessage(alert, today, withAmount: false),
    InstallmentDueAlert(:final debtName, :final dueDate) =>
      'Parcela · $debtName vence '
          '${AgendaEventTexts.whenFrom(dueDate, today)}.',
    PolicyRenewalAlert(:final policyName, :final renewalDate) =>
      '$policyName renova ${AgendaEventTexts.whenFrom(renewalDate, today)}.',
    CardLimitAlert(:final cardName) =>
      '$cardName está com mais de 80% do limite em uso.',
    StaleBalancesAlert(:final count) =>
      '${Formatters.count(count, 'conta', 'contas')} sem atualização '
          'de saldo.',
  };

  /// Resumo quando vários alertas chegam juntos.
  static String systemSummary(int count) =>
      'Você tem $count alertas novos. Abra o Alicerce para ver.';

  static IconData icon(AppAlert alert) => switch (alert) {
    UncategorizedTransactionsAlert() => LucideIcons.tags,
    GoalExceededAlert() => LucideIcons.target,
    StatementDueAlert() || CardLimitAlert() => LucideIcons.creditCard,
    InstallmentDueAlert() => LucideIcons.calendar,
    PolicyRenewalAlert() => LucideIcons.shield,
    StaleBalancesAlert() => LucideIcons.clock,
  };

  /// O nome do nível, dito em texto para a cor nunca ser a única pista.
  static String severityLabel(AlertSeverity severity) => switch (severity) {
    AlertSeverity.critical => 'Urgente',
    AlertSeverity.warning => 'Atenção',
    AlertSeverity.info => 'Informação',
  };

  static String _statementMessage(
    StatementDueAlert alert,
    DateTime today, {
    bool withAmount = true,
  }) {
    final when = alert.isOverdue
        ? 'está atrasada desde ${Formatters.date(alert.dueDate)}'
        : 'vence ${AgendaEventTexts.whenFrom(alert.dueDate, today)}';
    final amount = withAmount ? ' · ${Formatters.money(alert.remaining)}' : '';
    return 'Fatura ${alert.cardName} $when$amount';
  }
}
