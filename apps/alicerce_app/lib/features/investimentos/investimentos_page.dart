import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_sizes.dart';
import 'investimentos_providers.dart';
import 'widgets/goals_section.dart';
import 'widgets/investment_headline.dart';
import 'widgets/portfolio_evolution_card.dart';
import 'widgets/portfolio_section.dart';
import 'widgets/unallocated_notice.dart';
import '../../app/theme/screen_size.dart';

/// Investimentos: "para onde vai o dinheiro guardado?". Total e meta
/// mensal, os objetivos (reserva, projetos, independência), a evolução da
/// carteira e a carteira de ativos em tabela ou resumo.
class InvestimentosPage extends ConsumerWidget {
  const InvestimentosPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasUnallocated = ref.watch(
      portfolioProvider.select(
        (portfolio) => portfolio.value?.unallocated.isPositive ?? false,
      ),
    );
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
          constraints: const BoxConstraints(maxWidth: AppSizes.contentMaxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSizes.gridGap,
            children: [
              const InvestmentHeadline(),
              if (hasUnallocated) const UnallocatedNotice(),
              const GoalsSection(),
              const PortfolioEvolutionCard(),
              const PortfolioSection(),
            ],
          ),
        ),
      ),
    );
  }
}
