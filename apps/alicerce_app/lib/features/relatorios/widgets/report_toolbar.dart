import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../report_texts.dart';

/// Barra do alto da tela: o período (3, 6 ou 12 meses fechados, mais o mês
/// atual) e "Exportar CSV". [onExport] `null` desativa o botão (sem
/// lançamentos ou ainda carregando).
class ReportToolbar extends StatelessWidget {
  const ReportToolbar({
    super.key,
    required this.range,
    required this.onRangeChanged,
    required this.onExport,
  });

  final ReportRange range;
  final ValueChanged<ReportRange> onRangeChanged;
  final VoidCallback? onExport;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 12,
    runSpacing: 8,
    children: [
      Tooltip(
        message: 'Meses fechados mostrados, além do mês atual',
        child: SegmentedButton<ReportRange>(
          segments: [
            for (final option in ReportRange.values)
              ButtonSegment(
                value: option,
                label: Text(ReportTexts.rangeLabel(option)),
              ),
          ],
          selected: {range},
          showSelectedIcon: false,
          onSelectionChanged: (selection) => onRangeChanged(selection.single),
        ),
      ),
      OutlinedButton.icon(
        onPressed: onExport,
        icon: const Icon(LucideIcons.download, size: 16),
        label: const Text('Exportar CSV'),
      ),
    ],
  );
}
