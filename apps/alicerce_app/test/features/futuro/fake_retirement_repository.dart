import 'dart:async';

import 'package:alicerce_core/alicerce_core.dart';

/// A meta de independência em memória para os testes de tela: emite o plano
/// novo a cada gravação, como os streams do drift.
final class FakeRetirementRepository implements RetirementRepository {
  FakeRetirementRepository([this.plan = RetirementPlan.defaults]);

  RetirementPlan plan;
  final _changes = StreamController<void>.broadcast();

  /// Quantas vezes a tela salvou.
  int saveCount = 0;

  /// Faz a próxima leitura falhar (estado de erro da tela).
  bool shouldFail = false;

  @override
  Stream<RetirementPlan> watchPlan() async* {
    if (shouldFail) throw StateError('disco indisponível');
    yield plan;
    await for (final _ in _changes.stream) {
      yield plan;
    }
  }

  @override
  Future<void> save(RetirementPlan plan) async {
    if (!plan.isValid) throw ArgumentError(plan.problems().values.join());
    this.plan = plan;
    saveCount++;
    _changes.add(null);
  }
}
