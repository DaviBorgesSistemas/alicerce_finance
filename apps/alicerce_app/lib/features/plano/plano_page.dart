import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_sizes.dart';
import 'plano_providers.dart';
import 'widgets/emergency_reserve_callout.dart';
import 'widgets/goal_table_card.dart';
import 'widgets/goals_card.dart';
import 'widgets/group_budgets_card.dart';
import 'widgets/income_expense_card.dart';
import 'widgets/plan_kpis.dart';
import '../../app/theme/screen_size.dart';

/// Plano de gastos: "estamos dentro da meta?". KPIs do plano de hoje, o
/// gráfico renda × gastos, a reserva de emergência ideal, médias por
/// classificação (para editar) e as metas do mês com o gasto.
///
/// Em telas largas, gráfico e médias à esquerda e metas à direita
/// (proporção do protótipo, 1,55 : 1); nas estreitas, um embaixo do outro.
class PlanoPage extends ConsumerWidget {
  const PlanoPage({super.key});

  static const _mainColumnFlex = 155;
  static const _sideColumnFlex = 100;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(
      currentPlanProvider.select((plan) => plan.value?.summary),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide =
            constraints.maxWidth - 2 * context.pagePadding >=
            AppSizes.twoColumnsMinWidth;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            context.pagePadding,
            4,
            context.pagePadding,
            48,
          ),
          child: Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSizes.contentMaxWidth,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSizes.gridGap,
                children: [
                  PlanKpis(summary: summary),
                  if (isWide)
                    const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSizes.gridGap,
                      children: [
                        Expanded(
                          flex: _mainColumnFlex,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: AppSizes.gridGap,
                            children: [
                              IncomeExpenseCard(),
                              EmergencyReserveCallout(),
                              GroupBudgetsCard(),
                              GoalTableCard(),
                            ],
                          ),
                        ),
                        Expanded(flex: _sideColumnFlex, child: GoalsCard()),
                      ],
                    )
                  else ...const [
                    IncomeExpenseCard(),
                    EmergencyReserveCallout(),
                    GroupBudgetsCard(),
                    GoalsCard(),
                    GoalTableCard(),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
