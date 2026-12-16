import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/session/repositories.dart';
import '../lancamentos/importacao/statement_file_picker.dart';
import 'plano_controller.dart';

/// "Importar metas da planilha" (DAD-07): lê as abas "Metas" e
/// "Subcategorias" do `Financeiro 2026.xlsx`, mostra o que vai mudar e, se o
/// usuário confirmar, grava as metas no plano do mês atual.
///
/// Lê as dependências na criação, para continuar funcionando depois que o
/// botão que pediu a ação saiu da tela.
final class GoalsImportActions {
  GoalsImportActions(WidgetRef ref)
    : _pickFile = ref.read(statementFilePickerProvider),
      _categories = ref.read(categoryRepositoryProvider),
      _catalog = ref.read(categoryCatalogRepositoryProvider),
      _budgets = ref.read(budgetRepositoryProvider),
      _subcategoryBudgets = ref.read(subcategoryBudgetRepositoryProvider),
      _month = ref.read(planoControllerProvider).currentMonth;

  final StatementFilePicker _pickFile;
  final CategoryRepository _categories;
  final CategoryCatalogRepository _catalog;
  final BudgetRepository _budgets;
  final SubcategoryBudgetRepository _subcategoryBudgets;
  final Month _month;

  Future<void> importFromSpreadsheet(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final GoalsImportPlan plan;
    try {
      final file = await _pickFile();
      if (file == null) return;
      plan = planGoalsImport(
        goals: readSpreadsheetGoals(file.bytes),
        categories: await _categories.watchAll().first,
      );
    } on StatementFileFailure catch (failure) {
      _show(messenger, failure.message);
      return;
    } on Object {
      _show(messenger, 'Não foi possível abrir o arquivo. Tente de novo.');
      return;
    }
    if (plan.isEmpty) {
      _show(messenger, 'A aba "Metas" não tem nenhuma meta para importar.');
      return;
    }
    if (!context.mounted || !await _confirm(context, plan)) return;

    try {
      final result = await applyGoalsImport(
        plan: plan,
        month: _month,
        catalog: _catalog,
        budgets: _budgets,
        subcategoryBudgets: _subcategoryBudgets,
      );
      _show(messenger, _resultText(result));
    } on Object {
      _show(
        messenger,
        'Não foi possível gravar as metas. Seu plano continua como estava.',
      );
    }
  }

  static String _resultText(GoalsImportResult result) {
    final goals = '${result.goalCount} metas importadas';
    final created = result.createdSubcategoryCount;
    return created == 0
        ? '$goals.'
        : '$goals e $created subcategorias criadas.';
  }

  static Future<bool> _confirm(
    BuildContext context,
    GoalsImportPlan plan,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Importar metas da planilha?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Text(
              'Vamos gravar ${plan.goalCount} metas no plano deste mês. As '
              'subcategorias que ainda não existem serão criadas e as '
              'médias continuam como estão.',
            ),
            if (plan.unmatchedNames.isNotEmpty)
              Text(
                'Não encontramos categoria para: '
                '${plan.unmatchedNames.join(', ')}. Essas metas ficam de fora.',
              ),
          ],
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Importar metas'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  static void _show(ScaffoldMessengerState messenger, String message) =>
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
}
