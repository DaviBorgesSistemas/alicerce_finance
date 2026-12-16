import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session/repositories.dart';
import '../../app/state/when_all_loaded.dart';
import '../agenda/agenda_providers.dart';
import '../contas/contas_providers.dart';
import '../inicio/inicio_providers.dart';
import '../lancamentos/lancamentos_providers.dart';
import '../patrimonio/patrimonio_providers.dart';
import '../protecao/protecao_providers.dart';

/// As preferências de aviso deste computador, ao vivo.
final notificationSettingsProvider = StreamProvider<NotificationSettings>(
  (ref) => ref.watch(notificationSettingsRepositoryProvider).watch(),
);

/// Os compromissos que viram alerta. Sem os previstos, que nunca viram
/// alerta e custam a leitura de vários meses de lançamentos.
final _alertAgendaProvider = Provider<AsyncValue<Agenda>>((ref) {
  final today = ref.watch(todayProvider);
  final cards = ref.watch(creditCardsProvider);
  final totals = ref.watch(statementTotalsProvider);
  final debts = ref.watch(debtsProvider);
  final policies = ref.watch(insurancePoliciesProvider);
  return whenAllLoaded(
    [cards, totals, debts, policies],
    () => Agenda(
      cards: cards.requireValue,
      statementTotals: totals.requireValue,
      expected: const [],
      debts: debts.requireValue,
      policies: policies.requireValue,
      today: today,
    ),
  );
});

/// Os alertas de hoje, dos mais urgentes para os menos: alimentam o sino e
/// os avisos do Windows.
final appAlertsProvider = Provider<AsyncValue<List<AppAlert>>>((ref) {
  final today = ref.watch(todayProvider);
  final transactions = ref.watch(
    monthTransactionsProvider(ref.watch(homeMonthProvider)),
  );
  final goals = ref.watch(homeMonthGoalsProvider);
  final agenda = ref.watch(_alertAgendaProvider);
  final cards = ref.watch(creditCardsProvider);
  final totals = ref.watch(statementTotalsProvider);
  final accounts = ref.watch(accountsProvider);
  return whenAllLoaded(
    [transactions, goals, agenda, cards, totals, accounts],
    () => buildAppAlerts(
      today: today,
      uncategorizedThisMonth: transactions.requireValue
          .where((transaction) => transaction.isUncategorized)
          .length,
      monthGoals: goals.requireValue,
      agenda: agenda.requireValue,
      cardUsages: [
        for (final card in cards.requireValue)
          CardUsage(card: card, totals: totals.requireValue, today: today),
      ],
      accounts: accounts.requireValue,
    ),
  );
});

/// Quantos alertas pedem atenção (os só informativos não contam).
final attentionAlertCountProvider = Provider<int>(
  (ref) =>
      ref
          .watch(appAlertsProvider)
          .value
          ?.where((alert) => alert.severity != AlertSeverity.info)
          .length ??
      0,
);
