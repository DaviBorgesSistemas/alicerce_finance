import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/session/repositories.dart';
import '../../../ui/form_actions.dart';
import '../../../ui/money_field.dart';
import '../../../ui/side_panel.dart';

/// Abre o painel para definir ou alterar a meta de investimento mensal.
/// Meta zero tira a meta.
Future<void> showMonthlyGoalForm(
  BuildContext context, {
  required Money current,
}) => showSidePanel<void>(
  context,
  title: 'Meta de investimento mensal',
  width: 420,
  body: _MonthlyGoalForm(current: current),
);

class _MonthlyGoalForm extends ConsumerStatefulWidget {
  const _MonthlyGoalForm({required this.current});

  final Money current;

  @override
  ConsumerState<_MonthlyGoalForm> createState() => _MonthlyGoalFormState();
}

class _MonthlyGoalFormState extends ConsumerState<_MonthlyGoalForm> {
  late Money? _goal = widget.current;
  String? _saveError;
  bool _isSaving = false;

  Future<void> _submit() async {
    setState(() {
      _isSaving = true;
      _saveError = null;
    });
    try {
      await ref
          .read(householdRepositoryProvider)
          .saveMonthlyInvestmentGoal(_goal ?? Money.zero);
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
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 18,
    children: [
      MoneyField(
        label: 'Quanto investir por mês?',
        initialValue: widget.current.isZero ? null : widget.current,
        autofocus: true,
        isRequired: false,
        enabled: !_isSaving,
        onChanged: (value) => _goal = value,
        onSubmitted: _submit,
      ),
      const Text(
        'O progresso do mês soma os lançamentos das categorias de '
        'investimento, como "Aplicação em investimentos". Deixe o campo '
        'vazio para ficar sem meta.',
      ),
      FormActions(
        saveLabel: 'Salvar meta',
        isSaving: _isSaving,
        errorMessage: _saveError,
        onSave: _submit,
      ),
    ],
  );
}
