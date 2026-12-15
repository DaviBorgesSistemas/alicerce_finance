import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/money_text.dart';
import '../need_block.dart';
import '../protecao_providers.dart';
import 'need_form.dart';
import '../../../ui/section_bubble.dart';

/// Os três blocos da cobertura necessária. Na aba de um titular, cada bloco
/// tem "Configurar cobertura"; na da família, só os totais (PRO-01).
class NeedBlocksCard extends StatelessWidget {
  const NeedBlocksCard({super.key, required this.view});

  final ProtectionView view;

  /// Abaixo desta largura os blocos descem um para cada linha.
  static const _sideBySideMinWidth = 520.0;

  @override
  Widget build(BuildContext context) {
    final blocks = [
      for (final block in NeedBlock.values)
        _BlockTile(block: block, view: view),
    ];
    return AppCard(
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < _sideBySideMinWidth) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 20,
              children: blocks,
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 20,
            children: [for (final block in blocks) Expanded(child: block)],
          );
        },
      ),
    );
  }
}

class _BlockTile extends StatelessWidget {
  const _BlockTile({required this.block, required this.view});

  final NeedBlock block;
  final ProtectionView view;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final holder = view.selectedHolder;
    final need = view.selectedNeed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        SectionBubble(icon: block.icon),
        const SizedBox(height: 4),
        Text(block.title, style: AppTypography.body(weight: FontWeight.w600)),
        Text(
          block.description,
          style: AppTypography.small().copyWith(color: colors.muted),
        ),
        MoneyText(block.amountIn(view.coverage), size: 18),
        if (holder != null && need != null)
          TextButton.icon(
            onPressed: () => showNeedForm(
              context,
              block: block,
              holderName: holder.name,
              need: need,
              suggestedSuccession: view.suggestedSuccession,
            ),
            icon: const Icon(LucideIcons.settings2, size: 16),
            label: const Text('Configurar cobertura'),
          ),
      ],
    );
  }
}
