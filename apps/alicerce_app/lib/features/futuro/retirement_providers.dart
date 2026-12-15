import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session/repositories.dart';
import '../agenda/agenda_providers.dart';
import '../investimentos/investimentos_providers.dart';

/// A meta de independência salva pela família (ou o plano padrão).
final retirementPlanProvider = StreamProvider<RetirementPlan>(
  (ref) => ref.watch(retirementRepositoryProvider).watchPlan(),
);

/// Pessoas da família, atualizadas quando uma data de nascimento muda.
final peopleProvider = StreamProvider<List<Person>>(
  (ref) => ref.watch(personRepositoryProvider).watchAll(),
);

/// A pessoa cuja idade entra na conta: a escolhida na meta ou, enquanto
/// ninguém foi escolhido, o primeiro titular.
final retirementReferencePersonProvider = Provider<AsyncValue<Person?>>((ref) {
  final plan = ref.watch(retirementPlanProvider);
  final people = ref.watch(peopleProvider);
  return switch ((plan, people)) {
    (AsyncData(value: final plan), AsyncData(value: final people)) => AsyncData(
      _referencePersonOf(plan, people),
    ),
    (AsyncError(:final error, :final stackTrace), _) ||
    (
      _,
      AsyncError(:final error, :final stackTrace),
    ) => AsyncError(error, stackTrace),
    _ => const AsyncLoading(),
  };
});

Person? _referencePersonOf(RetirementPlan plan, List<Person> people) {
  for (final person in people) {
    if (person.id == plan.referencePersonId) return person;
  }
  for (final person in people) {
    if (person.isHolder) return person;
  }
  return null;
}

/// Idade de hoje da pessoa de referência; `null` enquanto a data de
/// nascimento dela não foi informada (sem idade não há simulação).
final retirementCurrentAgeProvider = Provider<AsyncValue<int?>>((ref) {
  final today = ref.watch(todayProvider);
  return ref
      .watch(retirementReferencePersonProvider)
      .whenData((person) => person?.ageOn(today));
});

/// Total investido hoje, o ponto de partida do simulador.
final retirementInvestedTodayProvider = Provider<AsyncValue<Money>>(
  (ref) =>
      ref.watch(portfolioProvider).whenData((portfolio) => portfolio.total),
);

/// A simulação da meta **salva**; `null` sem idade de referência. O Início
/// usa esta; a tela Futuro simula o rascunho dos controles por conta própria.
final savedRetirementProjectionProvider =
    Provider<AsyncValue<RetirementProjection?>>((ref) {
      final plan = ref.watch(retirementPlanProvider);
      final age = ref.watch(retirementCurrentAgeProvider);
      final invested = ref.watch(retirementInvestedTodayProvider);
      return switch ((plan, age, invested)) {
        (
          AsyncData(value: final plan),
          AsyncData(value: final age?),
          AsyncData(value: final invested),
        ) =>
          AsyncData(
            simulateRetirement(
              plan: plan,
              currentAge: age,
              investedToday: invested,
            ),
          ),
        (AsyncData(), AsyncData(value: null), AsyncData()) => const AsyncData(
          null,
        ),
        (AsyncError(:final error, :final stackTrace), _, _) ||
        (_, AsyncError(:final error, :final stackTrace), _) ||
        (
          _,
          _,
          AsyncError(:final error, :final stackTrace),
        ) => AsyncError(error, stackTrace),
        _ => const AsyncLoading(),
      };
    });
