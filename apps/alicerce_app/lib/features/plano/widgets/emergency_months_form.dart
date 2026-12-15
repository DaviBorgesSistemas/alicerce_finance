import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/session/repositories.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/form_actions.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/side_panel.dart';

/// Abre o painel para mudar quantos meses de custos essenciais a reserva de
/// emergência deve cobrir.
Future<void> showEmergencyMonthsForm(
  BuildContext context, {
  required EmergencyReserve reserve,
}) => showSidePanel<void>(
  context,
  title: 'Reserva de emergência',
  width: 420,
  body: _EmergencyMonthsForm(reserve: reserve),
);

class _EmergencyMonthsForm extends ConsumerStatefulWidget {
  const _EmergencyMonthsForm({required this.reserve});

  final EmergencyReserve reserve;

  @override
  ConsumerState<_EmergencyMonthsForm> createState() =>
      _EmergencyMonthsFormState();
}

class _EmergencyMonthsFormState extends ConsumerState<_EmergencyMonthsForm> {
  late final _months = TextEditingController(
    text: widget.reserve.months.toString(),
  );
  String? _monthsProblem;
  String? _saveError;
  bool _isSaving = false;

  int? get _typedMonths => int.tryParse(_months.text);

  @override
  void dispose() {
    _months.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final months = _typedMonths;
    final problem = EmergencyReserve.monthsProblem(months);
    setState(() {
      _monthsProblem = problem;
      _saveError = null;
    });
    if (problem != null) return;

    setState(() => _isSaving = true);
    try {
      await ref.read(householdRepositoryProvider).saveEmergencyMonths(months!);
      if (mounted) Navigator.of(context).pop();
    } on Object {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = 'Não foi possível salvar a reserva. Tente de novo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        TextField(
          controller: _months,
          enabled: !_isSaving,
          autofocus: true,
          maxLength: 2,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (_) => setState(() => _monthsProblem = null),
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            labelText: 'Quantos meses de custos essenciais?',
            hintText: 'Ex.: ${EmergencyReserve.defaultMonths}',
            errorText: _monthsProblem,
            counterText: '',
          ),
        ),
        Text(
          'Custos essenciais são as médias de despesas obrigatórias, '
          'financiamentos, dívidas e dízimo no plano de hoje: '
          '${Formatters.money(widget.reserve.essentialMonthlyCost)} por mês.',
        ),
        _TargetPreview(
          reserve: EmergencyReserve(
            months: _typedMonths ?? 0,
            essentialMonthlyCost: widget.reserve.essentialMonthlyCost,
          ),
        ),
        FormActions(
          saveLabel: 'Salvar reserva',
          isSaving: _isSaving,
          errorMessage: _saveError,
          onSave: _submit,
        ),
      ],
    );
  }
}

/// A reserva ideal com os meses digitados, para ver o efeito antes de
/// salvar.
class _TargetPreview extends StatelessWidget {
  const _TargetPreview({required this.reserve});

  final EmergencyReserve reserve;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Text(
          'Reserva ideal',
          style: AppTypography.small().copyWith(color: colors.muted),
        ),
        Text(
          Formatters.money(reserve.target),
          style: AppTypography.figure(size: 22).copyWith(color: colors.forest3),
        ),
      ],
    );
  }
}
