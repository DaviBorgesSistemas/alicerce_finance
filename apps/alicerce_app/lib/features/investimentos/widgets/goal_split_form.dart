import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/session/repositories.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/form_actions.dart';
import '../../../ui/money_field.dart';
import '../../../ui/side_panel.dart';

/// Abre o painel para dividir a meta de investimento mensal entre os
/// objetivos da carteira (INV-07).
Future<void> showGoalSplitForm(
  BuildContext context, {
  required MonthlyGoalSplit current,
}) => showSidePanel<void>(
  context,
  title: 'Distribuir a meta mensal',
  width: 440,
  body: _GoalSplitForm(current: current),
);

class _GoalSplitForm extends ConsumerStatefulWidget {
  const _GoalSplitForm({required this.current});

  final MonthlyGoalSplit current;

  @override
  ConsumerState<_GoalSplitForm> createState() => _GoalSplitFormState();
}

class _GoalSplitFormState extends ConsumerState<_GoalSplitForm> {
  late Map<InvestmentGoal, Money> _shares = {...widget.current.shares};
  String? _saveError;
  bool _isSaving = false;

  MonthlyGoalSplit get _split =>
      MonthlyGoalSplit(total: widget.current.total, shares: _shares);

  Future<void> _submit() async {
    final problem = _split.problem;
    if (problem != null) {
      setState(() => _saveError = problem);
      return;
    }
    setState(() {
      _isSaving = true;
      _saveError = null;
    });
    try {
      await ref.read(monthlyGoalSplitRepositoryProvider).saveShares(_shares);
      if (mounted) Navigator.of(context).pop();
    } on Object {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = 'Não foi possível salvar a divisão. Tente de novo.';
      });
    }
  }

  void _change(InvestmentGoal goal, Money? value) => setState(() {
    _saveError = null;
    _shares = {..._shares, goal: value ?? Money.zero};
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final split = _split;
    final unassigned = split.unassigned;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Text(
          'Meta mensal: ${Formatters.money(split.total)}. Diga quanto de '
          'cada mês vai para cada objetivo; o que sobrar fica sem destino.',
        ),
        for (final (index, goal) in MonthlyGoalSplit.goals.indexed)
          MoneyField(
            label: goal.label,
            initialValue: split.shareOf(goal).isZero
                ? null
                : split.shareOf(goal),
            autofocus: index == 0,
            isRequired: false,
            enabled: !_isSaving,
            onChanged: (value) => _change(goal, value),
            onSubmitted: _submit,
          ),
        Semantics(
          liveRegion: true,
          child: Text(
            unassigned.isNegative
                ? 'Passa da meta em ${Formatters.money(-unassigned)}'
                : 'Sem destino: ${Formatters.money(unassigned)}',
            style: AppTypography.body(weight: FontWeight.w700).copyWith(
              color: unassigned.isNegative ? colors.negative : colors.ink,
            ),
          ),
        ),
        FormActions(
          saveLabel: 'Salvar divisão',
          isSaving: _isSaving,
          errorMessage: _saveError,
          onSave: _submit,
        ),
      ],
    );
  }
}
