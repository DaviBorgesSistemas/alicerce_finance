import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_sizes.dart';
import 'patrimonio_providers.dart';
import 'widgets/composition_card.dart';
import 'widgets/debts_card.dart';
import 'widgets/institutions_card.dart';
import 'widgets/net_worth_evolution_card.dart';
import 'widgets/net_worth_side_cards.dart';
import 'widgets/possessions_card.dart';
import '../../app/theme/screen_size.dart';

/// Patrimônio: "quanto a família tem e quanto deve?". Investimentos por
/// instituição, evolução do patrimônio líquido, bens e dívidas na coluna
/// principal; totais e composição na lateral. Em janelas estreitas a
/// lateral vai para o alto, pois o patrimônio líquido é a resposta.
class PatrimonioPage extends ConsumerWidget {
  const PatrimonioPage({super.key});

  static const _sideColumnWidth = 380.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Mantém a fotografia do mês igual ao patrimônio de hoje.
    ref.watch(netWorthSnapshotKeeperProvider);

    const main = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSizes.gridGap,
      children: [
        InstitutionsCard(),
        NetWorthEvolutionCard(),
        PossessionsCard(),
        DebtsCard(),
      ],
    );
    const side = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSizes.gridGap,
      children: [NetWorthSideCards(), CompositionCard()],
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
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide =
                  constraints.maxWidth >= AppSizes.twoColumnsMinWidth;
              if (!isWide) {
                return const Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSizes.gridGap,
                  children: [side, main],
                );
              }
              return const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSizes.gridGap,
                children: [
                  Expanded(child: main),
                  SizedBox(width: _sideColumnWidth, child: side),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
