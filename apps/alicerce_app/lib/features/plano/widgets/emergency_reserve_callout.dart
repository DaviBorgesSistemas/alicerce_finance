import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/callout.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/load_error.dart';
import '../../../ui/skeleton_lines.dart';
import '../../investimentos/investimentos_providers.dart';
import '../plano_providers.dart';
import 'emergency_months_form.dart';

/// "A reserva de emergência ideal é de…" (PLA-05): meses × custos
/// essenciais pelas médias de hoje, com o lápis para mudar os meses.
class EmergencyReserveCallout extends ConsumerWidget {
  const EmergencyReserveCallout({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reserve = ref.watch(emergencyReserveProvider);
    final progress = ref.watch(emergencyReserveProgressProvider).value;
    final isPlanMissing = ref.watch(
      currentPlanProvider.select((plan) => plan.hasError),
    );
    // Sem o plano, o cartão das médias já mostra o erro; repetir aqui só
    // empilharia avisos iguais.
    if (isPlanMissing) return const SizedBox.shrink();
    return switch (reserve) {
      AsyncError() => LoadError(
        message: 'Não foi possível calcular a reserva de emergência.',
        onRetry: () => ref.invalidate(emergencyMonthsProvider),
      ),
      AsyncData(:final value) => Callout(
        icon: LucideIcons.piggyBank,
        accent: context.colors.forest3,
        message: _reserveMessage(context, value, progress),
        trailing: IconButton(
          onPressed: () => showEmergencyMonthsForm(context, reserve: value),
          tooltip: 'Alterar meses da reserva',
          icon: const Icon(LucideIcons.pencil, size: 16),
        ),
      ),
      _ => const SkeletonLines(count: 1, lineHeight: 68),
    };
  }
}

/// A frase da reserva, com o valor em destaque; sem custos essenciais no
/// plano, diz o que preencher.
InlineSpan _reserveMessage(
  BuildContext context,
  EmergencyReserve reserve,
  GoalProgress? progress,
) {
  if (!reserve.hasEssentialCosts) {
    return const TextSpan(
      text:
          'Preencha as médias das despesas obrigatórias, financiamentos, '
          'dívidas e dízimo para calcular a reserva de emergência ideal.',
    );
  }
  final strong = AppTypography.body(
    weight: FontWeight.w700,
  ).copyWith(color: context.colors.forest3);
  return TextSpan(
    children: [
      const TextSpan(
        text:
            'De acordo com o estilo de vida atual, a reserva de emergência '
            'ideal é de ',
      ),
      TextSpan(text: Formatters.money(reserve.target), style: strong),
      TextSpan(
        text:
            ' (${Formatters.count(reserve.months, 'mês', 'meses')} de '
            '${Formatters.money(reserve.essentialMonthlyCost)} em custos '
            'essenciais).',
      ),
      if (progress != null && progress.current.isPositive)
        TextSpan(
          text:
              ' Já há ${Formatters.money(progress.current)} alocado na '
              'carteira de investimentos para a reserva'
              '${progress.ratio == null ? '' : ' (${Formatters.percent(progress.ratio!)})'}.',
        ),
    ],
  );
}
