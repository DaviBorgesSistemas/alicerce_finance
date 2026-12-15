import 'retirement_plan.dart';

/// A meta de independência financeira da família (uma por família).
abstract interface class RetirementRepository {
  /// O plano salvo, ou [RetirementPlan.defaults] se a família ainda não
  /// salvou nenhum. Emite de novo a cada mudança.
  Stream<RetirementPlan> watchPlan();

  /// Grava o plano (cria na primeira vez, depois atualiza). Lança
  /// [ArgumentError] se o plano tiver problemas e [StateError] se a pessoa de
  /// referência não existir.
  Future<void> save(RetirementPlan plan);
}
