import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../relatorios_controller.dart';
import '../report_texts.dart';
import 'annual/year_navigator.dart';

/// Barra do alto da tela: a aba (Período ou Anual), o que ela escolhe (3, 6
/// ou 12 meses fechados, mais o mês atual; ou o ano) e "Exportar CSV".
/// [onExport] `null` desativa o botão (sem lançamentos ou ainda carregando).
class ReportToolbar extends StatelessWidget {
  const ReportToolbar({
    super.key,
    required this.tab,
    required this.onTabChanged,
    required this.range,
    required this.onRangeChanged,
    required this.year,
    required this.onPreviousYear,
    required this.onNextYear,
    required this.onExport,
  });

  final ReportTab tab;
  final ValueChanged<ReportTab> onTabChanged;
  final ReportRange range;
  final ValueChanged<ReportRange> onRangeChanged;
  final int year;

  /// `null` quando não há ano anterior com lançamentos.
  final VoidCallback? onPreviousYear;

  /// `null` quando já está no ano mais recente.
  final VoidCallback? onNextYear;
  final VoidCallback? onExport;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 12,
    runSpacing: 8,
    children: [
      Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          SegmentedButton<ReportTab>(
            segments: const [
              ButtonSegment(value: ReportTab.period, label: Text('Período')),
              ButtonSegment(value: ReportTab.annual, label: Text('Anual')),
            ],
            selected: {tab},
            showSelectedIcon: false,
            onSelectionChanged: (selection) => onTabChanged(selection.single),
          ),
          switch (tab) {
            ReportTab.period => Tooltip(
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
                onSelectionChanged: (selection) =>
                    onRangeChanged(selection.single),
              ),
            ),
            ReportTab.annual => YearNavigator(
              year: year,
              onPrevious: onPreviousYear,
              onNext: onNextYear,
            ),
          },
        ],
      ),
      OutlinedButton.icon(
        onPressed: onExport,
        icon: const Icon(LucideIcons.download, size: 16),
        label: const Text('Exportar CSV'),
      ),
    ],
  );
}
