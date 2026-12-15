import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session/repositories.dart';
import '../../app/state/when_all_loaded.dart';
import '../../ui/category_picker.dart';
import '../categorias/categories_provider.dart';
import '../contas/contas_providers.dart';
import '../lancamentos/lancamentos_providers.dart';
import '../patrimonio/patrimonio_providers.dart';
import '../protecao/protecao_providers.dart';
import 'agenda_controller.dart';
import 'agenda_month.dart';

/// Hoje, sem hora.
final todayProvider = Provider<DateTime>(
  (ref) => dateOnly(ref.watch(clockProvider)()),
);

/// Os lançamentos previstos de [month] (recorrências dos dois meses
/// anteriores ainda não lançadas). Mês passado não tem previstos.
final expectedTransactionsProvider =
    Provider.family<AsyncValue<List<ExpectedTransaction>>, Month>((ref, month) {
      final currentMonth = Month.of(ref.watch(todayProvider));
      if (month.isBefore(currentMonth)) return const AsyncValue.data([]);

      final twoMonthsBefore = ref.watch(
        monthTransactionsProvider(month.plus(-2)),
      );
      final monthBefore = ref.watch(monthTransactionsProvider(month.previous));
      final sameMonth = ref.watch(monthTransactionsProvider(month));
      final categories = ref.watch(categoriesProvider);
      return whenAllLoaded(
        [twoMonthsBefore, monthBefore, sameMonth, categories],
        () => forecastRecurring(
          month: month,
          twoMonthsBefore: twoMonthsBefore.requireValue,
          monthBefore: monthBefore.requireValue,
          sameMonth: sameMonth.requireValue,
          categoriesById: {
            for (final category in categories.requireValue)
              category.id: category,
          },
        ),
      );
    });

/// A agenda com os previstos do mês atual até [lastMonth] (pelo menos até
/// o próximo, para cobrir os próximos 30 dias).
final agendaProvider = Provider.family<AsyncValue<Agenda>, Month>((
  ref,
  lastMonth,
) {
  final today = ref.watch(todayProvider);
  final currentMonth = Month.of(today);
  final until = lastMonth.isAfter(currentMonth.next)
      ? lastMonth
      : currentMonth.next;
  final forecasts = [
    for (var month = currentMonth; !month.isAfter(until); month = month.next)
      ref.watch(expectedTransactionsProvider(month)),
  ];
  final cards = ref.watch(creditCardsProvider);
  final totals = ref.watch(statementTotalsProvider);
  final debts = ref.watch(debtsProvider);
  final policies = ref.watch(insurancePoliciesProvider);
  return whenAllLoaded(
    [cards, totals, debts, policies, ...forecasts],
    () => Agenda(
      cards: cards.requireValue,
      statementTotals: totals.requireValue,
      expected: [for (final forecast in forecasts) ...forecast.requireValue],
      debts: debts.requireValue,
      policies: policies.requireValue,
      today: today,
    ),
  );
});

/// O mês que a Agenda está mostrando, já calculado.
final agendaMonthProvider = Provider<AsyncValue<AgendaMonth>>((ref) {
  final month = ref.watch(
    agendaControllerProvider.select((view) => view.month),
  );
  final transactions = ref.watch(monthTransactionsProvider(month));
  final agenda = ref.watch(agendaProvider(month));
  final categories = ref.watch(categoriesProvider);
  final accounts = ref.watch(accountsProvider);
  return whenAllLoaded(
    [transactions, agenda, categories, accounts],
    () => AgendaMonth.build(
      month: month,
      transactions: transactions.requireValue,
      agenda: agenda.requireValue,
      categoriesById: {
        for (final category in categories.requireValue) category.id: category,
      },
      accountsBalance: Money.sum(
        accounts.requireValue.map((account) => account.balance),
      ),
    ),
  );
});

/// As faturas atrasadas e os compromissos dos próximos [days] dias, sem os
/// fechamentos de fatura (que não pedem ação).
final upcomingEventsProvider =
    Provider.family<AsyncValue<List<AgendaEvent>>, int>((ref, days) {
      final currentMonth = Month.of(ref.watch(todayProvider));
      return ref
          .watch(agendaProvider(currentMonth))
          .whenData(
            (agenda) => [
              for (final event in agenda.upcoming(days: days))
                if (event is! StatementClosingEvent) event,
            ],
          );
    });

/// "Tentar de novo" depois de um erro: lê de novo tudo o que a agenda usa.
void retryAgenda(WidgetRef ref) => ref
  ..invalidate(monthTransactionsProvider)
  ..invalidate(categoriesProvider)
  ..invalidate(accountsProvider)
  ..invalidate(creditCardsProvider)
  ..invalidate(statementTotalsProvider)
  ..invalidate(debtsProvider)
  ..invalidate(insurancePoliciesProvider);

/// O que as listas da agenda mostram ao lado de cada item: a categoria e o
/// nome da conta ou do cartão.
typedef AgendaLabels = ({
  Map<String, CategoryOption> categories,
  Map<String, String> means,
});

/// Rótulos das listas; vazios enquanto carregam (as linhas aparecem sem
/// ícone de categoria e sem o nome da conta, sem travar a tela).
final agendaLabelsProvider = Provider<AgendaLabels>((ref) {
  final categories = ref.watch(categoriesProvider).value ?? const [];
  final meansOptions = ref.watch(paymentMeansOptionsProvider).value ?? const [];
  return (
    categories: {
      for (final category in categories)
        category.id: categoryOptionOf(category),
    },
    means: {for (final option in meansOptions) option.means.id: option.label},
  );
});
