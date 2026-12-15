import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/session/repositories.dart';
import '../../../ui/money_field.dart';
import '../../../ui/side_panel.dart';
import '../../../ui/form_actions.dart';

/// Abre o painel "Atualizar saldo" de uma conta.
Future<void> showBalanceForm(
  BuildContext context, {
  required Account account,
}) => showSidePanel<void>(
  context,
  title: 'Atualizar saldo · ${account.displayName}',
  width: 400,
  body: _BalanceForm(account: account),
);

class _BalanceForm extends ConsumerStatefulWidget {
  const _BalanceForm({required this.account});

  final Account account;

  @override
  ConsumerState<_BalanceForm> createState() => _BalanceFormState();
}

class _BalanceFormState extends ConsumerState<_BalanceForm> {
  final _formKey = GlobalKey<FormState>();
  late Money? _balance = widget.account.balance;
  String? _saveError;
  bool _isSaving = false;

  Future<void> _submit() async {
    final balance = _balance;
    if (!_formKey.currentState!.validate() || balance == null) return;

    setState(() {
      _isSaving = true;
      _saveError = null;
    });
    try {
      await ref
          .read(accountRepositoryProvider)
          .updateBalance(widget.account.id, balance);
      if (mounted) Navigator.of(context).pop();
    } on Object {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = 'Não foi possível atualizar o saldo. Tente de novo.';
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
          MoneyField(
            label: 'Saldo atual',
            initialValue: widget.account.balance,
            allowNegative: true,
            autofocus: true,
            onChanged: (value) => _balance = value,
            onSubmitted: _submit,
          ),
          const Text(
            'Confira o saldo no app do banco. Cheque especial: use o sinal '
            'de menos (-150,00).',
          ),
          FormActions(
            saveLabel: 'Atualizar saldo',
            isSaving: _isSaving,
            errorMessage: _saveError,
            onSave: _submit,
          ),
        ],
      ),
    );
  }
}
