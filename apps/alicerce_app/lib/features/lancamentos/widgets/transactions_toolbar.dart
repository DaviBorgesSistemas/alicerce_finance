import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/month_navigator.dart';
import '../../../ui/notice_banner.dart';

/// Topo do cartão de lançamentos: navegação por mês, filtros, importar
/// extrato, transferir e novo lançamento; embaixo, o aviso de lançamentos sem categoria.
class TransactionsToolbar extends StatelessWidget {
  const TransactionsToolbar({
    super.key,
    required this.month,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.isFilterBarOpen,
    required this.isFilterActive,
    required this.onToggleFilters,
    required this.onImportStatement,
    required this.onNewTransfer,
    required this.onNewTransaction,
    required this.uncategorizedCount,
    required this.isShowingOnlyUncategorized,
    required this.onToggleOnlyUncategorized,
  });

  final Month month;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final bool isFilterBarOpen;
  final bool isFilterActive;
  final VoidCallback onToggleFilters;
  final VoidCallback onImportStatement;
  final VoidCallback onNewTransfer;
  final VoidCallback onNewTransaction;
  final int uncategorizedCount;
  final bool isShowingOnlyUncategorized;
  final VoidCallback onToggleOnlyUncategorized;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 10,
            children: [
              MonthNavigator(
                month: month,
                onPrevious: onPreviousMonth,
                onNext: onNextMonth,
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  IconButton(
                    tooltip: isFilterBarOpen
                        ? 'Esconder filtros'
                        : 'Mostrar filtros',
                    isSelected: isFilterBarOpen || isFilterActive,
                    style: IconButton.styleFrom(
                      backgroundColor: isFilterActive
                          ? colors.accentSoft
                          : null,
                    ),
                    icon: Icon(
                      LucideIcons.listFilter,
                      color: isFilterActive ? colors.forest2 : null,
                    ),
                    onPressed: onToggleFilters,
                  ),
                  OutlinedButton.icon(
                    onPressed: onImportStatement,
                    icon: const Icon(LucideIcons.upload, size: 17),
                    label: const Text('Importar extrato'),
                  ),
                  OutlinedButton.icon(
                    onPressed: onNewTransfer,
                    icon: const Icon(LucideIcons.arrowRightLeft, size: 17),
                    label: const Text('Transferir'),
                  ),
                  FilledButton.icon(
                    onPressed: onNewTransaction,
                    icon: const Icon(LucideIcons.plus, size: 18),
                    label: const Text('Novo lançamento'),
                  ),
                ],
              ),
            ],
          ),
          if (uncategorizedCount > 0)
            NoticeBanner(
              icon: LucideIcons.circleAlert,
              message:
                  '${Formatters.count(uncategorizedCount, 'lançamento', 'lançamentos')} '
                  'sem categoria em ${Formatters.monthName(month)}.',
              action: TextButton(
                onPressed: onToggleOnlyUncategorized,
                child: Text(
                  isShowingOnlyUncategorized ? 'Ver todos' : 'Filtrar',
                ),
              ),
            ),
        ],
      ),
    );
  }
}
