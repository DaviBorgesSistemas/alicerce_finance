import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/session/repositories.dart';
import '../../../app/theme/app_colors.dart';
import '../../../ui/form_actions.dart';
import '../../../ui/money_field.dart';
import '../../../ui/side_panel.dart';
import '../../../ui/undo_snack_bar.dart';

/// Abre o painel de cadastro ([existing] nulo) ou de edição de um
/// financiamento ou dívida.
Future<void> showDebtForm(BuildContext context, {Debt? existing}) =>
    showSidePanel<void>(
      context,
      title: existing == null ? 'Nova dívida' : 'Editar dívida',
      width: 460,
      body: _DebtForm(existing: existing),
    );

class _DebtForm extends ConsumerStatefulWidget {
  const _DebtForm({required this.existing});

  final Debt? existing;

  @override
  ConsumerState<_DebtForm> createState() => _DebtFormState();
}

class _DebtFormState extends ConsumerState<_DebtForm> {
  final _formKey = GlobalKey<FormState>();
  late final DebtDraft _initial =
      widget.existing?.toDraft() ?? DebtDraft(name: '');
  late final _name = TextEditingController(text: _initial.name);
  late final _institution = TextEditingController(text: _initial.institution);
  late final _remaining = TextEditingController(
    text: _initial.remainingInstallments?.toString() ?? '',
  );
  late final _dueDay = TextEditingController(
    text: _initial.dueDay?.toString() ?? '',
  );
  late DebtType _type = _initial.type;
  late Money? _balance = _initial.balance;
  late Money? _installment = _initial.installment;
  Map<DebtField, String> _problems = const {};
  String? _saveError;
  bool _isSaving = false;

  @override
  void dispose() {
    _name.dispose();
    _institution.dispose();
    _remaining.dispose();
    _dueDay.dispose();
    super.dispose();
  }

  DebtDraft _draft() => DebtDraft(
    name: _name.text,
    type: _type,
    institution: _institution.text,
    balance: _balance ?? Money.zero,
    installment: _installment ?? Money.zero,
    remainingInstallments: int.tryParse(_remaining.text.trim()),
    dueDay: int.tryParse(_dueDay.text.trim()),
  );

  Future<void> _submit() async {
    final hasValidAmounts = _formKey.currentState!.validate();
    final draft = _draft();
    setState(() {
      _problems = draft.problems();
      _saveError = null;
    });
    if (!hasValidAmounts || _problems.isNotEmpty) return;

    setState(() => _isSaving = true);
    final repository = ref.read(debtRepositoryProvider);
    final existing = widget.existing;
    try {
      if (existing == null) {
        await repository.create(draft);
      } else {
        await repository.update(existing.id, draft);
      }
      if (mounted) Navigator.of(context).pop();
    } on Object {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = 'Não foi possível salvar a dívida. Tente de novo.';
      });
    }
  }

  /// Exclui na hora e oferece "Desfazer", em vez de pedir confirmação.
  Future<void> _delete(Debt debt) async {
    final repository = ref.read(debtRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await repository.delete(debt.id);
    } on Object {
      if (mounted) setState(() => _saveError = 'Não foi possível excluir.');
      return;
    }
    navigator.pop();
    showUndoSnackBarOn(
      messenger,
      message: '${debt.name} excluída.',
      onUndo: () => repository.restore(debt.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 18,
        children: [
          TextFormField(
            controller: _name,
            autofocus: true,
            enabled: !_isSaving,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Descrição',
              hintText: 'Ex.: Financiamento do carro',
              errorText: _problems[DebtField.name],
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Expanded(
                child: DropdownButtonFormField<DebtType>(
                  isExpanded: true,
                  initialValue: _type,
                  decoration: const InputDecoration(labelText: 'Tipo'),
                  items: [
                    for (final type in DebtType.values)
                      DropdownMenuItem(value: type, child: Text(type.label)),
                  ],
                  onChanged: _isSaving
                      ? null
                      : (type) => setState(() => _type = type ?? _type),
                ),
              ),
              Expanded(
                child: TextFormField(
                  controller: _institution,
                  enabled: !_isSaving,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Instituição ou credor',
                  ),
                ),
              ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Expanded(
                child: MoneyField(
                  label: 'Saldo devedor',
                  initialValue: _initial.balance,
                  enabled: !_isSaving,
                  errorText: _problems[DebtField.balance],
                  onChanged: (value) => _balance = value,
                ),
              ),
              Expanded(
                child: MoneyField(
                  label: 'Parcela mensal',
                  initialValue: _initial.installment,
                  enabled: !_isSaving,
                  errorText: _problems[DebtField.installment],
                  onChanged: (value) => _installment = value,
                ),
              ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Expanded(
                child: _WholeNumberField(
                  controller: _remaining,
                  label: 'Parcelas restantes',
                  enabled: !_isSaving,
                  errorText: _problems[DebtField.remainingInstallments],
                ),
              ),
              Expanded(
                child: _WholeNumberField(
                  controller: _dueDay,
                  label: 'Dia de vencimento',
                  helperText: 'Aparece na Agenda',
                  enabled: !_isSaving,
                  errorText: _problems[DebtField.dueDay],
                  onSubmitted: _submit,
                ),
              ),
            ],
          ),
          FormActions(
            saveLabel: 'Salvar dívida',
            isSaving: _isSaving,
            errorMessage: _saveError,
            onSave: _submit,
            leading: [
              if (existing != null)
                TextButton.icon(
                  onPressed: _isSaving ? null : () => _delete(existing),
                  style: TextButton.styleFrom(
                    foregroundColor: context.colors.negative,
                  ),
                  icon: const Icon(LucideIcons.trash2, size: 16),
                  label: const Text('Excluir'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Campo de número inteiro (parcelas, dia do mês); vazio = não informado.
class _WholeNumberField extends StatelessWidget {
  const _WholeNumberField({
    required this.controller,
    required this.label,
    required this.enabled,
    this.helperText,
    this.errorText,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final bool enabled;
  final String? helperText;
  final String? errorText;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    enabled: enabled,
    keyboardType: TextInputType.number,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
    textInputAction: onSubmitted == null
        ? TextInputAction.next
        : TextInputAction.done,
    onFieldSubmitted: onSubmitted == null ? null : (_) => onSubmitted!(),
    decoration: InputDecoration(
      labelText: label,
      helperText: helperText,
      errorText: errorText,
    ),
  );
}
