import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/session/repositories.dart';
import '../../../app/theme/swatch_palette.dart';
import '../../../ui/money_field.dart';
import '../../../ui/side_panel.dart';
import '../../../ui/swatch_picker.dart';
import '../account_type_label.dart';
import '../../../ui/form_actions.dart';
import '../../../ui/owner_field.dart';

/// Abre o painel de cadastro ([existing] nulo) ou edição de uma conta.
Future<void> showAccountForm(
  BuildContext context, {
  required List<Person> people,
  Account? existing,
}) => showSidePanel<void>(
  context,
  title: existing == null ? 'Nova conta' : 'Editar conta',
  body: _AccountForm(people: people, existing: existing),
);

class _AccountForm extends ConsumerStatefulWidget {
  const _AccountForm({required this.people, required this.existing});

  final List<Person> people;
  final Account? existing;

  @override
  ConsumerState<_AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends ConsumerState<_AccountForm> {
  final _formKey = GlobalKey<FormState>();
  late final AccountDraft _initial =
      widget.existing?.toDraft() ??
      AccountDraft(
        institution: '',
        colorHex: SwatchPalette.defaultAccountHex,
        ownerPersonId: firstHolderId(widget.people),
      );
  late final _institution = TextEditingController(text: _initial.institution);
  late final _nickname = TextEditingController(text: _initial.nickname);
  late final _initials = TextEditingController(
    text: widget.existing == null ? '' : _initial.initials,
  );
  late AccountType _type = _initial.type;
  late String? _ownerPersonId = _initial.ownerPersonId;
  late String _colorHex = _initial.colorHex;
  late Money? _balance = _initial.balance;
  Map<AccountField, String> _problems = const {};
  String? _saveError;
  bool _isSaving = false;

  @override
  void dispose() {
    _institution.dispose();
    _nickname.dispose();
    _initials.dispose();
    super.dispose();
  }

  AccountDraft _draft() => AccountDraft(
    institution: _institution.text,
    nickname: _nickname.text,
    initials: _initials.text,
    ownerPersonId: _ownerPersonId,
    type: _type,
    colorHex: _colorHex,
    balance: _balance ?? Money.zero,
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
    final repository = ref.read(accountRepositoryProvider);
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
        _saveError = 'Não foi possível salvar a conta. Tente de novo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 18,
        children: [
          TextFormField(
            controller: _institution,
            autofocus: true,
            enabled: !_isSaving,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Banco ou instituição',
              hintText: 'Ex.: Banco Inter',
              errorText: _problems[AccountField.institution],
            ),
          ),
          TextFormField(
            controller: _nickname,
            enabled: !_isSaving,
            onFieldSubmitted: (_) => _submit(),
            decoration: const InputDecoration(
              labelText: 'Apelido (opcional)',
              hintText: 'Ex.: Reserva, Salário',
              helperText: 'Ajuda a diferenciar duas contas no mesmo banco.',
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Expanded(
                child: DropdownButtonFormField<AccountType>(
                  isExpanded: true,
                  initialValue: _type,
                  decoration: const InputDecoration(labelText: 'Tipo'),
                  items: [
                    for (final type in AccountType.values)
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
                  noOwnerLabel: 'Conjunta',
                  enabled: !_isSaving,
                  onChanged: (id) => setState(() => _ownerPersonId = id),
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
                  label: 'Saldo atual',
                  initialValue: _initial.balance,
                  allowNegative: true,
                  onChanged: (value) => _balance = value,
                  onSubmitted: _submit,
                ),
              ),
              Expanded(
                child: TextFormField(
                  controller: _initials,
                  enabled: !_isSaving,
                  maxLength: AccountDraft.maxInitialsLength,
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [
                    FilteringTextInputFormatter.deny(RegExp(r'\s')),
                  ],
                  onFieldSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(
                    labelText: 'Sigla do selo',
                    hintText: 'Ex.: NU',
                    helperText: 'Vazia: as 2 primeiras letras.',
                    counterText: '',
                  ),
                ),
              ),
            ],
          ),
          SwatchPicker(
            label: 'Cor do selo',
            selectedHex: _colorHex,
            enabled: !_isSaving,
            onSelected: (hex) => setState(() => _colorHex = hex),
          ),
          FormActions(
            saveLabel: 'Salvar conta',
            isSaving: _isSaving,
            errorMessage: _saveError ?? _problems[AccountField.color],
            onSave: _submit,
          ),
        ],
      ),
    );
  }
}
