import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/session/repositories.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/undo_snack_bar.dart';
import '../plano_controller.dart';
import '../plano_providers.dart';

/// "Recalcular" (PLA-03): troca as médias do plano de hoje pelo gasto médio
/// dos 3 meses fechados anteriores, sem mexer nas metas. Em vez de pedir
/// confirmação, o aviso traz "Desfazer".
class RecalculateAveragesButton extends ConsumerStatefulWidget {
  const RecalculateAveragesButton({super.key, required this.plan});

  final CurrentPlan plan;

  @override
  ConsumerState<RecalculateAveragesButton> createState() =>
      _RecalculateAveragesButtonState();
}

class _RecalculateAveragesButtonState
    extends ConsumerState<RecalculateAveragesButton> {
  var _isRecalculating = false;

  @override
  Widget build(BuildContext context) {
    final currentMonth = ref.watch(
      planoControllerProvider.select((view) => view.currentMonth),
    );
    final months = AverageRecalculation.monthsBefore(currentMonth);
    return Tooltip(
      message:
          'Usa os gastos de ${Formatters.monthRange(months.from, months.to)}. '
          'As metas não mudam.',
      child: OutlinedButton.icon(
        onPressed: _isRecalculating ? null : _recalculate,
        icon: const Icon(LucideIcons.refreshCw, size: 15),
        label: const Text('Recalcular médias'),
      ),
    );
  }

  Future<void> _recalculate() async {
    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(budgetRepositoryProvider);
    final currentMonth = ref.read(planoControllerProvider).currentMonth;
    final months = AverageRecalculation.monthsBefore(currentMonth);
    final period = Formatters.monthRange(months.from, months.to);

    setState(() => _isRecalculating = true);
    try {
      final spending = await repository
          .watchSpending(from: months.from, to: months.to)
          .first;
      final recalculation = AverageRecalculation.of(
        firstMonth: months.from,
        lastMonth: months.to,
        categories: widget.plan.categories,
        currentValues: widget.plan.valuesByCategoryId,
        spending: spending,
        categoryIdsBudgetedBySubcategory:
            widget.plan.categoryIdsBudgetedBySubcategory,
      );
      if (!recalculation.hasSpending) {
        _showMessage(messenger, 'Não há lançamentos de $period para calcular.');
        return;
      }
      if (recalculation.drafts.isEmpty) {
        _showMessage(messenger, 'As médias já batem com $period.');
        return;
      }

      final previousValues = [
        for (final draft in recalculation.drafts)
          CategoryBudgetDraft(
            categoryId: draft.categoryId,
            values: widget.plan.valuesOf(draft.categoryId),
          ),
      ];
      await repository.save(currentMonth, recalculation.drafts);
      showUndoSnackBarOn(
        messenger,
        message:
            '${Formatters.count(recalculation.drafts.length, 'média recalculada', 'médias recalculadas')} '
            'com $period.',
        onUndo: () => repository.save(currentMonth, previousValues),
      );
    } on Object {
      _showMessage(
        messenger,
        'Não foi possível recalcular as médias. Tente de novo.',
      );
    } finally {
      if (mounted) setState(() => _isRecalculating = false);
    }
  }

  static void _showMessage(ScaffoldMessengerState messenger, String text) =>
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text)));
}
