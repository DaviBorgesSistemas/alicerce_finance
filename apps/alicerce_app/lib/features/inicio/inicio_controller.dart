import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O pilar aberto no cartão da saúde financeira. Continua o mesmo ao sair e
/// voltar para a tela.
final selectedPillarProvider = NotifierProvider<SelectedPillar, HealthPillar>(
  SelectedPillar.new,
);

class SelectedPillar extends Notifier<HealthPillar> {
  @override
  HealthPillar build() => HealthPillar.monthControl;

  void select(HealthPillar pillar) => state = pillar;
}
