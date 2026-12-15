import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_sizes.dart';
import '../../../ui/app_card.dart';
import '../../../ui/empty_state.dart';
import '../../../ui/load_error.dart';
import '../../../ui/skeleton_lines.dart';
import '../retirement_controller.dart';
import '../retirement_providers.dart';
import 'retirement_callout.dart';
import 'retirement_chart_card.dart';
import 'retirement_controls_card.dart';
import 'retirement_settings_form.dart';

/// A seção "Independência financeira": o simulador de aposentadoria. Sem a
/// data de nascimento de quem vai se aposentar não há o que simular, então
/// a seção pede essa data em vez de mostrar um gráfico vazio.
class RetirementSection extends ConsumerWidget {
  const RetirementSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final simulation = ref.watch(retirementSimulationProvider);
    return switch (simulation) {
      AsyncError() => AppCard(
        child: LoadError(
          message: 'Não foi possível carregar o simulador de aposentadoria.',
          onRetry: () {
            ref
              ..invalidate(retirementPlanProvider)
              ..invalidate(peopleProvider);
          },
        ),
      ),
      AsyncData(value: final projection?) => _Simulator(projection: projection),
      AsyncData() => const _MissingBirthDate(),
      _ => const AppCard(child: SkeletonLines(count: 2, lineHeight: 140)),
    };
  }
}

/// O simulador com dados: gráfico à esquerda e resposta e controles à
/// direita; em janelas estreitas, a resposta e os controles descem.
class _Simulator extends StatelessWidget {
  const _Simulator({required this.projection});

  final RetirementProjection projection;

  @override
  Widget build(BuildContext context) {
    final chart = RetirementChartCard(projection: projection);
    final side = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSizes.gridGap,
      children: [
        RetirementCallout(projection: projection),
        RetirementControlsCard(projection: projection),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < AppSizes.twoColumnsMinWidth) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSizes.gridGap,
              children: [chart, side],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSizes.gridGap,
            children: [
              // Mesma proporção do protótipo (1,55 para 1).
              Expanded(flex: 155, child: chart),
              Expanded(flex: 100, child: side),
            ],
          );
        },
      ),
    );
  }
}

/// Sem a data de nascimento (ou sem ninguém cadastrado) não há idade.
class _MissingBirthDate extends ConsumerWidget {
  const _MissingBirthDate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasPerson =
        ref.watch(retirementReferencePersonProvider).value != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: AppCard(
        title: 'Independência financeira',
        child: EmptyState(
          icon: LucideIcons.umbrella,
          message: hasPerson
              ? 'Para simular, informe a data de nascimento de quem vai se '
                    'aposentar.'
              : 'Para simular, cadastre as pessoas da família e informe a '
                    'data de nascimento de quem vai se aposentar.',
          action: hasPerson
              ? FilledButton(
                  onPressed: () => showRetirementSettings(context),
                  child: const Text('Informar data de nascimento'),
                )
              : null,
        ),
      ),
    );
  }
}
