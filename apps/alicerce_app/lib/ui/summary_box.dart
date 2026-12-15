import 'package:material_ui/material_ui.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_sizes.dart';
import '../app/theme/app_typography.dart';

/// Uma linha do resumo: rótulo à esquerda, valor à direita.
typedef SummaryLine = ({String label, Widget value});

/// Caixa verde-clara de totais no topo de uma lista (`.summary-lines` do
/// protótipo): "Total em contas", "Limite total".
class SummaryBox extends StatelessWidget {
  const SummaryBox({super.key, required this.lines});

  final List<SummaryLine> lines;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.all(AppSizes.gap),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: colors.limeSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.lime.withValues(alpha: 0.4)),
      ),
      child: Column(
        spacing: 8,
        children: [
          for (final line in lines)
            Row(
              children: [
                Expanded(
                  child: Text(
                    line.label,
                    style: AppTypography.body().copyWith(color: colors.ink2),
                  ),
                ),
                DefaultTextStyle.merge(
                  style: TextStyle(color: colors.forest),
                  child: line.value,
                ),
              ],
            ),
        ],
      ),
    );
  }
}
