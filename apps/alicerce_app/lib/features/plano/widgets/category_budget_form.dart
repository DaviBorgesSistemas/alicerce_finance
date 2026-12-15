import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/session/repositories.dart';
import '../../../ui/field_pair.dart';
import '../../../ui/form_actions.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/money_field.dart';
import '../../../ui/side_panel.dart';
import '../plano_controller.dart';

/// Abre o painel de média e meta mensais de uma categoria (PLA-13 e clique
/// no nome da meta).
Future<void> showCategoryBudgetForm(
  BuildContext context, {
  required Category category,
  required BudgetValues current,
}) => showSidePanel<void>(
  context,
  title: category.name,
  width: 420,
  body: _CategoryBudgetForm(category: category, current: current),
);

class _CategoryBudgetForm extends ConsumerStatefulWidget {
  const _CategoryBudgetForm({required this.category, required this.current});

  final Category category;
  final BudgetValues current;

  @override
  ConsumerState<_CategoryBudgetForm> createState() =>
      _CategoryBudgetFormState();
}

class _CategoryBudgetFormState extends ConsumerState<_CategoryBudgetForm> {
  final _formKey = GlobalKey<FormState>();
  late Money? _average = widget.current.average;
  late Money? _goal = widget.current.goal;
  String? _saveError;
  bool _isSaving = false;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final draft = CategoryBudgetDraft(
      categoryId: widget.category.id,
      values: BudgetValues(
        average: _average ?? Money.zero,
        goal: _goal ?? Money.zero,
      ),
    );
    setState(() {
      _isSaving = true;
      _saveError = null;
    });
    try {
      final month = ref.read(planoControllerProvider).currentMonth;
      await ref.read(budgetRepositoryProvider).save(month, [draft]);
      if (mounted) Navigator.of(context).pop();
    } on Object {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = 'Não foi possível salvar a meta. Tente de novo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentMonth = ref.watch(
      planoControllerProvider.select((view) => view.currentMonth),
    );
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 18,
        children: [
          FieldPair(
            first: MoneyField(
              label: 'Valor médio mensal',
              initialValue: widget.current.average,
              isRequired: false,
              acceptsArithmetic: true,
              autofocus: true,
              onChanged: (value) => _average = value,
              onSubmitted: _submit,
            ),
            second: MoneyField(
              label: 'Meta mensal',
              initialValue: widget.current.goal,
              isRequired: false,
              acceptsArithmetic: true,
              onChanged: (value) => _goal = value,
              onSubmitted: _submit,
            ),
          ),
          Text(
            'Vale a partir de ${Formatters.month(currentMonth)}; os meses '
            'anteriores não mudam. Aceita contas, como 20*21 (marmita × dias '
            'úteis). Zere os dois valores para tirar a categoria do plano.',
          ),
          FormActions(
            saveLabel: 'Salvar meta',
            isSaving: _isSaving,
            errorMessage: _saveError,
            onSave: _submit,
          ),
        ],
      ),
    );
  }
}
