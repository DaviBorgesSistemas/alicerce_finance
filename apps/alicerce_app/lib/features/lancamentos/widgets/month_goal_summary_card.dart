import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../ui/app_card.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/goal_summary_table.dart';
import '../../../ui/skeleton_lines.dart';
import '../../plano/plano_providers.dart';

/// "Resumo por classificação" do mês de Lançamentos (LAN-22): quanto saiu em
/// cada classificação, a meta e quanto ainda dá para gastar. Some se o mês
/// não tem meta nem gasto ou se o resumo não carregar.
class MonthGoalSummaryCard extends ConsumerWidget {
  const MonthGoalSummaryCard({super.key, required this.month});

  final Month month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaries = ref.watch(monthGoalGroupSummariesProvider(month));
    return switch (summaries) {
      AsyncData(:final value) when value.isEmpty => const SizedBox.shrink(),
      AsyncData(:final value) => AppCard(
        title: 'Resumo por classificação · ${Formatters.month(month)}',
        child: GoalSummaryTable(
          summaries: value,
          categoriesInitiallyVisible: false,
        ),
      ),
      // É um resumo extra: se não carregar, a tabela do mês já avisa o erro
      // (e oferece tentar de novo) e este cartão não repete o aviso.
      AsyncError() => const SizedBox.shrink(),
      _ => const AppCard(child: SkeletonLines(count: 3, lineHeight: 36)),
    };
  }
}
