import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/navigation/destinations.dart';
import '../../ui/format/formatters.dart';
import '../backup/backup_dialogs.dart';
import '../backup/backup_files.dart';
import '../lancamentos/lancamentos_controller.dart';
import 'annual_providers.dart';
import 'relatorios_providers.dart';

/// O que os botões e as linhas da tela Relatórios fazem: exportar o
/// relatório (do período ou do ano) em CSV e abrir os lançamentos por trás de um número.
final class RelatoriosActions {
  const RelatoriosActions(this._context, this._ref);

  final BuildContext _context;
  final WidgetRef _ref;

  /// Abre Lançamentos no [month], sem filtros.
  void showMonth(Month month) {
    _ref
        .read(lancamentosControllerProvider.notifier)
        .showMonthWithoutFilters(month);
    _goToLancamentos();
  }

  /// Abre Lançamentos filtrado pela categoria, no mês mais recente em que
  /// ela teve movimento (Lançamentos mostra um mês por vez).
  void showCategory(CategoryTrend row, List<Month> months) {
    final latestIndex = row.amounts.lastIndexWhere((amount) => !amount.isZero);
    _ref.read(lancamentosControllerProvider.notifier)
      ..showMonthWithoutFilters(months[latestIndex])
      ..showFiltered(TransactionFilter(categoryId: row.category.id));
    _goToLancamentos();
  }

  /// Pergunta onde salvar e grava o relatório do período em CSV: fluxo de
  /// caixa, saídas e entradas por categoria e tags.
  Future<void> exportCsv() async {
    final messenger = ScaffoldMessenger.of(_context);
    final files = _ref.read(backupFilesProvider);
    final cashFlow = _ref.read(cashFlowReportProvider).value;
    final expenses = _ref.read(categoryTrendProvider(TrendSide.expenses)).value;
    final income = _ref.read(categoryTrendProvider(TrendSide.income)).value;
    final tags = _ref.read(tagTotalsProvider).value;
    // O botão só fica ativo com tudo carregado (veja [canExportProvider]).
    if (cashFlow == null || expenses == null || income == null) return;
    if (tags == null) return;

    final String? path;
    try {
      path = await files.saveText(
        suggestedName: ReportCsv.fileName(cashFlow),
        content: ReportCsv.build(
          cashFlow: cashFlow,
          expenses: expenses,
          income: income,
          tags: tags,
          monthLabel: Formatters.month,
        ),
        type: csvType,
      );
    } on Object {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Não foi possível salvar o arquivo. Tente de novo.'),
          ),
        );
      return;
    }
    if (path == null || !_context.mounted) return;
    await showFileSavedDialog(
      _context,
      title: 'Relatório exportado',
      path: path,
    );
  }

  /// Pergunta onde salvar e grava o relatório do ano escolhido em CSV:
  /// resumo, mês a mês, categorias, renda por titular, patrimônio e
  /// investimentos em 31/12.
  Future<void> exportAnnualCsv() async {
    final messenger = ScaffoldMessenger.of(_context);
    final files = _ref.read(backupFilesProvider);
    final report = _ref.read(annualReportProvider).value;
    final wealth = _ref.read(annualWealthProvider).value;
    // O botão só fica ativo com tudo carregado (veja [canExportAnnualProvider]).
    if (report == null || wealth == null) return;

    final String? path;
    try {
      path = await files.saveText(
        suggestedName: AnnualReportCsv.fileName(report),
        content: AnnualReportCsv.build(
          report: report,
          wealth: wealth,
          monthLabel: Formatters.month,
        ),
        type: csvType,
      );
    } on Object {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Não foi possível salvar o arquivo. Tente de novo.'),
          ),
        );
      return;
    }
    if (path == null || !_context.mounted) return;
    await showFileSavedDialog(
      _context,
      title: 'Relatório anual exportado',
      path: path,
    );
  }

  void _goToLancamentos() =>
      GoRouter.of(_context).go(Destination.lancamentos.path);
}
