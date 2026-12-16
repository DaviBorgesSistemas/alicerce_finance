import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'retirement_providers.dart';

/// Quanto do futuro o gráfico do simulador mostra (FUT-04).
enum RetirementChartRange {
  twoYears('2 anos', 2),
  fiveYears('5 anos', 5),
  tenYears('10 anos', 10),
  maximum('Máximo', null);

  const RetirementChartRange(this.label, this.years);

  final String label;

  /// `null` = até o fim da projeção.
  final int? years;

  /// Os pontos até a idade atual + [years]; todos, no "Máximo".
  List<RetirementPoint> filter(List<RetirementPoint> points, int currentAge) {
    final years = this.years;
    if (years == null) return points;
    return [
      for (final point in points)
        if (point.age <= currentAge + years) point,
    ];
  }
}

final retirementChartRangeProvider =
    NotifierProvider<RetirementChartRangeController, RetirementChartRange>(
      RetirementChartRangeController.new,
    );

/// O intervalo escolhido; continua igual ao sair e voltar para a tela. Não
/// grava nada.
class RetirementChartRangeController extends Notifier<RetirementChartRange> {
  @override
  RetirementChartRange build() => RetirementChartRange.maximum;

  void show(RetirementChartRange range) => state = range;
}

final retirementShowNegativesProvider =
    NotifierProvider<RetirementShowNegativesController, bool>(
      RetirementShowNegativesController.new,
    );

/// A chave "Negativos" do gráfico (FUT-07): mostra o patrimônio abaixo de
/// zero depois que os saques esgotam o que havia. Continua igual ao sair e
/// voltar para a tela. Não grava nada.
class RetirementShowNegativesController extends Notifier<bool> {
  @override
  bool build() => false;

  void show({required bool isShown}) => state = isShown;
}

final retirementDraftProvider =
    NotifierProvider<RetirementDraftController, RetirementPlan?>(
      RetirementDraftController.new,
    );

/// Os ajustes dos controles deslizantes, ainda não salvos (FUT-06). `null` =
/// nenhum ajuste: a tela mostra o plano salvo.
class RetirementDraftController extends Notifier<RetirementPlan?> {
  @override
  RetirementPlan? build() {
    // Depois de "Salvar meta", o rascunho some sozinho quando o plano salvo
    // chega igual a ele; assim a tela não pisca com o valor antigo.
    ref.listen(retirementPlanProvider, (_, saved) {
      final draft = state;
      final savedPlan = saved.value;
      if (draft == null || savedPlan == null) return;
      if (withSavedSettings(draft, savedPlan) == savedPlan) state = null;
    });
    return null;
  }

  void change(RetirementPlan plan) => state = plan;

  /// Volta ao plano salvo.
  void discard() => state = null;
}

/// O rascunho com a pessoa e a expectativa de vida do plano salvo: elas se
/// mudam nas configurações, que gravam na hora, e não nos controles.
RetirementPlan withSavedSettings(RetirementPlan draft, RetirementPlan saved) =>
    draft.copyWith(
      lifeExpectancy: saved.lifeExpectancy,
      referencePersonId: saved.referencePersonId,
    );

/// O plano que os controles mostram: o rascunho, se houver, ou o salvo.
final retirementWorkingPlanProvider = Provider<AsyncValue<RetirementPlan>>((
  ref,
) {
  final draft = ref.watch(retirementDraftProvider);
  return ref
      .watch(retirementPlanProvider)
      .whenData(
        (saved) => draft == null ? saved : withSavedSettings(draft, saved),
      );
});

/// Há ajustes que ainda não foram salvos (habilita "Salvar meta" e
/// "Desfazer").
final isRetirementDraftDirtyProvider = Provider<bool>((ref) {
  final working = ref.watch(retirementWorkingPlanProvider).value;
  final saved = ref.watch(retirementPlanProvider).value;
  return working != null && saved != null && working != saved;
});

/// A simulação do plano dos controles (rascunho ou salvo); `null` sem a
/// data de nascimento da pessoa de referência.
final retirementSimulationProvider =
    Provider<AsyncValue<RetirementProjection?>>((ref) {
      final plan = ref.watch(retirementWorkingPlanProvider);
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
