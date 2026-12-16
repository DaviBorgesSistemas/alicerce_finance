import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../ui/app_card.dart';
import '../../../ui/empty_state.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/goal_summary_table.dart';
import '../../../ui/skeleton_lines.dart';
import '../plano_controller.dart';
import '../plano_providers.dart';

/// "Meta × gasto × restante" (PLA-16): a tabela por classificação e
/// categoria do mês (ou ano) que as metas ao lado estão mostrando.
class GoalTableCard extends ConsumerWidget {
  const GoalTableCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(planoControllerProvider);
    final summaries = ref.watch(goalGroupSummariesProvider);
    final periodName = switch (view.period) {
      PlanPeriod.monthly => Formatters.month(view.month),
      PlanPeriod.annual => '${view.month.year}',
    };
    // É um resumo das metas ao lado: se não carregar, o cartão de metas já
    // avisa o erro (e oferece tentar de novo) e este não repete o aviso.
    if (summaries.hasError) return const SizedBox.shrink();
    return AppCard(
      title: 'Meta × gasto × restante · $periodName',
      child: switch (summaries) {
        AsyncData(:final value) when value.isEmpty => const EmptyState(
          icon: LucideIcons.table,
          message: 'Sem metas nem gastos neste período para resumir.',
        ),
        AsyncData(:final value) => GoalSummaryTable(summaries: value),
        _ => const SkeletonLines(count: 5, lineHeight: 36),
      },
    );
  }
}
