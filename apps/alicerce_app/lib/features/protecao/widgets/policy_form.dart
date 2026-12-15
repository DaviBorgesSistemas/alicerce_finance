import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/session/repositories.dart';
import '../../../app/theme/app_colors.dart';
import '../../../ui/date_field.dart';
import '../../../ui/form_actions.dart';
import '../../../ui/money_field.dart';
import '../../../ui/owner_field.dart';
import '../../../ui/side_panel.dart';
import '../../../ui/undo_snack_bar.dart';

/// Abre o painel de cadastro ([existing] nulo) ou de edição de uma apólice.
/// [holders] são os titulares que podem ser o segurado; [initialInsuredId]
/// sugere o segurado de uma apólice nova (o titular da aba aberta).
Future<void> showPolicyForm(
  BuildContext context, {
  required List<Person> holders,
  InsurancePolicy? existing,
  String? initialInsuredId,
}) => showSidePanel<void>(
  context,
  title: existing == null ? 'Nova apólice' : 'Editar apólice',
  width: 460,
  body: _PolicyForm(
    holders: holders,
    existing: existing,
    initialInsuredId: initialInsuredId,
  ),
);

class _PolicyForm extends ConsumerStatefulWidget {
  const _PolicyForm({
    required this.holders,
    required this.existing,
    required this.initialInsuredId,
  });

  final List<Person> holders;
  final InsurancePolicy? existing;
  final String? initialInsuredId;

  @override
  ConsumerState<_PolicyForm> createState() => _PolicyFormState();
}

class _PolicyFormState extends ConsumerState<_PolicyForm> {
  late final InsurancePolicyDraft _initial =
      widget.existing?.toDraft() ??
      InsurancePolicyDraft(
        insurer: '',
        insuredPersonId:
            widget.initialInsuredId ?? firstHolderId(widget.holders),
      );
  late final _insurer = TextEditingController(text: _initial.insurer);
  late InsuranceType _type = _initial.type;
  late String? _insuredPersonId = _initial.insuredPersonId;
  late DateTime? _renewalDate = _initial.renewalDate;
  late Money? _coverage = _initial.coverage;
  late Money? _premium = _initial.premium;
  Map<InsurancePolicyField, String> _problems = const {};
  String? _saveError;
  bool _isSaving = false;

  @override
  void dispose() {
    _insurer.dispose();
    super.dispose();
  }

  InsurancePolicyDraft _draft() => InsurancePolicyDraft(
    insurer: _insurer.text,
    type: _type,
    coverage: _coverage ?? Money.zero,
    premium: _premium ?? Money.zero,
    insuredPersonId: _insuredPersonId,
    renewalDate: _renewalDate,
  );

  Future<void> _submit() async {
    final draft = _draft();
    setState(() {
      _problems = draft.problems();
      _saveError = null;
    });
    if (_problems.isNotEmpty) return;

    setState(() => _isSaving = true);
    final repository = ref.read(insurancePolicyRepositoryProvider);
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
        _saveError = 'Não foi possível salvar a apólice. Tente de novo.';
      });
    }
  }

  /// Exclui na hora e oferece "Desfazer", em vez de pedir confirmação.
  Future<void> _delete(InsurancePolicy policy) async {
    final repository = ref.read(insurancePolicyRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await repository.delete(policy.id);
    } on Object {
      if (mounted) setState(() => _saveError = 'Não foi possível excluir.');
      return;
    }
    navigator.pop();
    showUndoSnackBarOn(
      messenger,
      message: 'Apólice ${policy.insurer} excluída.',
      onUndo: () => repository.restore(policy.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Expanded(
              child: TextFormField(
                controller: _insurer,
                autofocus: true,
                enabled: !_isSaving,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Seguradora',
                  errorText: _problems[InsurancePolicyField.insurer],
                ),
              ),
            ),
            Expanded(
              child: DropdownButtonFormField<InsuranceType>(
                isExpanded: true,
                initialValue: _type,
                decoration: const InputDecoration(labelText: 'Tipo'),
                items: [
                  for (final type in InsuranceType.values)
                    DropdownMenuItem(value: type, child: Text(type.label)),
                ],
                onChanged: _isSaving
                    ? null
                    : (type) => setState(() => _type = type ?? _type),
              ),
            ),
          ],
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Expanded(
              child: OwnerField(
                label: 'Segurado',
                people: widget.holders,
                ownerPersonId: _insuredPersonId,
                noOwnerLabel: 'Toda a família',
                enabled: !_isSaving,
                onChanged: (personId) =>
                    setState(() => _insuredPersonId = personId),
              ),
            ),
            Expanded(
              child: DateField(
                label: 'Renovação',
                initialValue: _renewalDate,
                enabled: !_isSaving,
                onChanged: (date) => _renewalDate = date,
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
                label: 'Capital segurado',
                initialValue: _initial.coverage,
                enabled: !_isSaving,
                errorText: _problems[InsurancePolicyField.coverage],
                onChanged: (value) => _coverage = value,
              ),
            ),
            Expanded(
              child: MoneyField(
                label: 'Prêmio mensal',
                initialValue: _initial.premium,
                enabled: !_isSaving,
                errorText: _problems[InsurancePolicyField.premium],
                onChanged: (value) => _premium = value,
                onSubmitted: _submit,
              ),
            ),
          ],
        ),
        FormActions(
          saveLabel: 'Salvar apólice',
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
    );
  }
}
