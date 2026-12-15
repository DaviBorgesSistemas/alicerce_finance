import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/session/repositories.dart';
import '../../../app/theme/app_colors.dart';
import '../../../ui/form_actions.dart';
import '../../../ui/money_field.dart';
import '../../../ui/owner_field.dart';
import '../../../ui/side_panel.dart';
import '../../../ui/undo_snack_bar.dart';

/// Abre o painel de cadastro ([existing] nulo) ou de edição de um bem.
Future<void> showPossessionForm(
  BuildContext context, {
  required List<Person> people,
  Possession? existing,
}) => showSidePanel<void>(
  context,
  title: existing == null ? 'Novo bem' : 'Editar bem',
  width: 440,
  body: _PossessionForm(people: people, existing: existing),
);

class _PossessionForm extends ConsumerStatefulWidget {
  const _PossessionForm({required this.people, required this.existing});

  final List<Person> people;
  final Possession? existing;

  @override
  ConsumerState<_PossessionForm> createState() => _PossessionFormState();
}

class _PossessionFormState extends ConsumerState<_PossessionForm> {
  final _formKey = GlobalKey<FormState>();
  late final PossessionDraft _initial =
      widget.existing?.toDraft() ?? PossessionDraft(name: '');
  late final _name = TextEditingController(text: _initial.name);
  late PossessionType _type = _initial.type;
  late String? _ownerPersonId = _initial.ownerPersonId;
  late Money? _value = _initial.value;
  Map<PossessionField, String> _problems = const {};
  String? _saveError;
  bool _isSaving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  PossessionDraft _draft() => PossessionDraft(
    name: _name.text,
    type: _type,
    value: _value ?? Money.zero,
    ownerPersonId: _ownerPersonId,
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
    final repository = ref.read(possessionRepositoryProvider);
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
        _saveError = 'Não foi possível salvar o bem. Tente de novo.';
      });
    }
  }

  /// Exclui na hora e oferece "Desfazer", em vez de pedir confirmação.
  Future<void> _delete(Possession possession) async {
    final repository = ref.read(possessionRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await repository.delete(possession.id);
    } on Object {
      if (mounted) setState(() => _saveError = 'Não foi possível excluir.');
      return;
    }
    navigator.pop();
    showUndoSnackBarOn(
      messenger,
      message: '${possession.name} excluído.',
      onUndo: () => repository.restore(possession.id),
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
              hintText: 'Ex.: Apartamento, Carro',
              errorText: _problems[PossessionField.name],
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Expanded(
                child: DropdownButtonFormField<PossessionType>(
                  isExpanded: true,
                  initialValue: _type,
                  decoration: const InputDecoration(labelText: 'Tipo'),
                  items: [
                    for (final type in PossessionType.values)
                      DropdownMenuItem(value: type, child: Text(type.label)),
                  ],
                  onChanged: _isSaving
                      ? null
                      : (type) => setState(() => _type = type ?? _type),
                ),
              ),
              Expanded(
                child: OwnerField(
                  people: widget.people,
                  ownerPersonId: _ownerPersonId,
                  noOwnerLabel: 'Família',
                  enabled: !_isSaving,
                  onChanged: (id) => setState(() => _ownerPersonId = id),
                ),
              ),
            ],
          ),
          MoneyField(
            label: 'Valor estimado',
            initialValue: _initial.value,
            enabled: !_isSaving,
            errorText: _problems[PossessionField.value],
            onChanged: (value) => _value = value,
            onSubmitted: _submit,
          ),
          FormActions(
            saveLabel: 'Salvar bem',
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
