import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/format/formatters.dart';
import '../plano_controller.dart';

/// Barra das metas: mês (ou ano) com setas, período Mensal/Anual, ordem e
/// "Adicionar meta". [onAdd] `null` desativa o botão (mês passado).
class GoalsToolbar extends StatelessWidget {
  const GoalsToolbar({
    super.key,
    required this.view,
    required this.onPrevious,
    required this.onNext,
    required this.onPeriodChanged,
    required this.onNextSort,
    required this.onAdd,
    this.onImport,
  });

  final PlanoView view;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final ValueChanged<PlanPeriod> onPeriodChanged;
  final VoidCallback onNextSort;
  final VoidCallback? onAdd;

  /// "Importar metas da planilha"; `null` esconde o botão (mês passado).
  final VoidCallback? onImport;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isAnnual = view.period == PlanPeriod.annual;
    final sortName = sortLabel(view.sort);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: isAnnual ? 'Ano anterior' : 'Mês anterior',
                  icon: const Icon(LucideIcons.chevronLeft),
                  onPressed: onPrevious,
                ),
                Flexible(
                  child: Semantics(
                    header: true,
                    liveRegion: true,
                    child: Text(
                      isAnnual
                          ? 'Ano de ${view.month.year}'
                          : Formatters.monthTitle(view.month),
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.cardTitle().copyWith(
                        color: colors.ink,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: isAnnual ? 'Próximo ano' : 'Próximo mês',
                  icon: const Icon(LucideIcons.chevronRight),
                  onPressed: onNext,
                ),
              ],
            ),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4,
              children: [
                SegmentedButton<PlanPeriod>(
                  segments: const [
                    ButtonSegment(
                      value: PlanPeriod.monthly,
                      label: Text('Mensal'),
                    ),
                    ButtonSegment(
                      value: PlanPeriod.annual,
                      label: Text('Anual'),
                    ),
                  ],
                  selected: {view.period},
                  showSelectedIcon: false,
                  onSelectionChanged: (selection) =>
                      onPeriodChanged(selection.single),
                ),
                IconButton(
                  tooltip: 'Ordenar: $sortName. Clique para trocar.',
                  icon: const Icon(LucideIcons.arrowDownUp),
                  onPressed: onNextSort,
                ),
                if (onImport != null)
                  IconButton(
                    tooltip: 'Importar metas da planilha',
                    icon: const Icon(LucideIcons.fileSpreadsheet),
                    onPressed: onImport,
                  ),
                IconButton(
                  tooltip: onAdd == null
                      ? 'Meses passados são só para consulta'
                      : 'Adicionar meta',
                  icon: const Icon(LucideIcons.circlePlus),
                  onPressed: onAdd,
                ),
              ],
            ),
          ],
        ),
        Text(
          'Ordenado por: $sortName',
          style: AppTypography.small().copyWith(color: colors.muted),
        ),
      ],
    );
  }
}

/// Nome da ordem como aparece na tela.
String sortLabel(GoalSort sort) => switch (sort) {
  GoalSort.average => 'Maior média',
  GoalSort.goal => 'Maior meta',
  GoalSort.spent => 'Maior gasto',
  GoalSort.name => 'Nome (A–Z)',
};
