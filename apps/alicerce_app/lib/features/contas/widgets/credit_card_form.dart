import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/session/repositories.dart';
import '../../../app/theme/swatch_palette.dart';
import '../../../ui/money_field.dart';
import '../../../ui/side_panel.dart';
import '../../../ui/swatch_picker.dart';
import '../../../ui/form_actions.dart';
import '../../../ui/owner_field.dart';

/// Abre o painel de cadastro ([existing] nulo) ou edição de um cartão.
Future<void> showCreditCardForm(
  BuildContext context, {
  required List<Person> people,
  required List<Account> accounts,
  CreditCard? existing,
}) => showSidePanel<void>(
  context,
  title: existing == null ? 'Novo cartão' : 'Editar cartão',
  body: _CreditCardForm(people: people, accounts: accounts, existing: existing),
);

class _CreditCardForm extends ConsumerStatefulWidget {
  const _CreditCardForm({
    required this.people,
    required this.accounts,
    required this.existing,
  });

  final List<Person> people;
  final List<Account> accounts;
  final CreditCard? existing;

  @override
  ConsumerState<_CreditCardForm> createState() => _CreditCardFormState();
}

class _CreditCardFormState extends ConsumerState<_CreditCardForm> {
  final _formKey = GlobalKey<FormState>();
  late final CreditCardDraft _initial =
      widget.existing?.toDraft() ?? _newCardDraft();
  late final _name = TextEditingController(text: _initial.name);
  late final _lastFourDigits = TextEditingController(
    text: _initial.lastFourDigits,
  );
  late final _closingDay = TextEditingController(
    text: _initial.closingDay?.toString() ?? '',
  );
  late final _dueDay = TextEditingController(
    text: _initial.dueDay?.toString() ?? '',
  );
  late String? _ownerPersonId = _initial.ownerPersonId;
  late String? _paymentAccountId = _initial.paymentAccountId;
  late CreditCardVariant? _variant = _initial.variant;
  late String _colorHex = _initial.colorHex;
  late Money? _limit = _initial.limit;
  Map<CreditCardField, String> _problems = const {};
  String? _saveError;
  bool _isSaving = false;

  /// Cartão novo: o primeiro titular, pago pela primeira conta dele.
  CreditCardDraft _newCardDraft() {
    final ownerId = firstHolderId(widget.people);
    final ownerAccounts = widget.accounts.where(
      (account) => account.ownerPersonId == ownerId,
    );
    return CreditCardDraft(
      name: '',
      lastFourDigits: '',
      closingDay: null,
      dueDay: null,
      colorHex: SwatchPalette.defaultCardHex,
      ownerPersonId: ownerId,
      paymentAccountId: ownerAccounts.firstOrNull?.id,
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _lastFourDigits.dispose();
    _closingDay.dispose();
    _dueDay.dispose();
    super.dispose();
  }

  CreditCardDraft _draft() => CreditCardDraft(
    name: _name.text,
    lastFourDigits: _lastFourDigits.text,
    closingDay: int.tryParse(_closingDay.text),
    dueDay: int.tryParse(_dueDay.text),
    limit: _limit ?? Money.zero,
    colorHex: _colorHex,
    ownerPersonId: _ownerPersonId,
    paymentAccountId: _paymentAccountId,
    variant: _variant,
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
    final repository = ref.read(creditCardRepositoryProvider);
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
        _saveError = 'Não foi possível salvar o cartão. Tente de novo.';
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Expanded(
                flex: 2,
                child: TextFormField(
                  controller: _name,
                  autofocus: true,
                  enabled: !_isSaving,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: 'Nome do cartão',
                    hintText: 'Ex.: Inter Black',
                    errorText: _problems[CreditCardField.name],
                  ),
                ),
              ),
              Expanded(
                child: _DigitsField(
                  controller: _lastFourDigits,
                  label: 'Final',
                  hint: '1234',
                  maxLength: 4,
                  enabled: !_isSaving,
                  errorText: _problems[CreditCardField.lastFourDigits],
                  onSubmitted: _submit,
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
                  people: widget.people,
                  ownerPersonId: _ownerPersonId,
                  noOwnerLabel: 'Não definido',
                  enabled: !_isSaving,
                  onChanged: (id) => setState(() => _ownerPersonId = id),
                ),
              ),
              Expanded(
                child: MoneyField(
                  label: 'Limite',
                  initialValue: _initial.limit,
                  onChanged: (value) => _limit = value,
                  onSubmitted: _submit,
                ),
              ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Expanded(
                child: _DigitsField(
                  controller: _closingDay,
                  label: 'Dia do fechamento',
                  hint: 'Ex.: 5',
                  maxLength: 2,
                  enabled: !_isSaving,
                  errorText: _problems[CreditCardField.closingDay],
                  onSubmitted: _submit,
                ),
              ),
              Expanded(
                child: _DigitsField(
                  controller: _dueDay,
                  label: 'Dia do vencimento',
                  hint: 'Ex.: 12',
                  maxLength: 2,
                  enabled: !_isSaving,
                  errorText: _problems[CreditCardField.dueDay],
                  onSubmitted: _submit,
                ),
              ),
            ],
          ),
          _VariantField(
            variant: _variant,
            enabled: !_isSaving,
            onChanged: (variant) => setState(() => _variant = variant),
          ),
          _PaymentAccountField(
            accounts: widget.accounts,
            paymentAccountId: _paymentAccountId,
            enabled: !_isSaving,
            onChanged: (id) => setState(() => _paymentAccountId = id),
          ),
          SwatchPicker(
            label: 'Cor do cartão',
            selectedHex: _colorHex,
            enabled: !_isSaving,
            onSelected: (hex) => setState(() => _colorHex = hex),
          ),
          FormActions(
            saveLabel: 'Salvar cartão',
            isSaving: _isSaving,
            errorMessage: _saveError ?? _problems[CreditCardField.color],
            onSave: _submit,
          ),
        ],
      ),
    );
  }
}

/// Campo só de números (final do cartão, dias do mês).
class _DigitsField extends StatelessWidget {
  const _DigitsField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.maxLength,
    required this.enabled,
    required this.errorText,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final int maxLength;
  final bool enabled;
  final String? errorText;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      maxLength: maxLength,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      onFieldSubmitted: (_) => onSubmitted(),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        errorText: errorText,
        counterText: '',
      ),
    );
  }
}

/// Conta que paga a fatura, ou "Escolher depois".
class _PaymentAccountField extends StatelessWidget {
  const _PaymentAccountField({
    required this.accounts,
    required this.paymentAccountId,
    required this.enabled,
    required this.onChanged,
  });

  final List<Account> accounts;
  final String? paymentAccountId;
  final bool enabled;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final isKnownAccount = accounts.any(
      (account) => account.id == paymentAccountId,
    );
    return DropdownButtonFormField<String?>(
      isExpanded: true,
      initialValue: isKnownAccount ? paymentAccountId : null,
      decoration: const InputDecoration(
        labelText: 'Conta que paga a fatura',
        helperText: 'O pagamento da fatura sai desta conta.',
      ),
      items: [
        for (final account in accounts)
          DropdownMenuItem(value: account.id, child: Text(account.displayName)),
        const DropdownMenuItem(child: Text('Escolher depois')),
      ],
      onChanged: enabled ? onChanged : null,
    );
  }
}

/// Platinum, Gold, Bandeirado, Company ou nenhuma (CON-07).
class _VariantField extends StatelessWidget {
  const _VariantField({
    required this.variant,
    required this.enabled,
    required this.onChanged,
  });

  final CreditCardVariant? variant;
  final bool enabled;
  final ValueChanged<CreditCardVariant?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<CreditCardVariant?>(
      isExpanded: true,
      initialValue: variant,
      decoration: const InputDecoration(
        labelText: 'Variante do cartão',
        helperText: 'Aparece abaixo do nome do cartão.',
      ),
      items: [
        const DropdownMenuItem(child: Text('Sem variante')),
        for (final option in CreditCardVariant.values)
          DropdownMenuItem(value: option, child: Text(option.label)),
      ],
      onChanged: enabled ? onChanged : null,
    );
  }
}
