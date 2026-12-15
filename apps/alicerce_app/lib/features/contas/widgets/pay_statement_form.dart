import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/session/repositories.dart';
import '../../../ui/date_field.dart';
import '../../../ui/field_pair.dart';
import '../../../ui/form_actions.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/money_field.dart';
import '../../../ui/side_panel.dart';

/// Abre o painel "Pagar fatura": conta, valor (o que falta, ou menos para
/// pagar só uma parte) e data.
Future<void> showPayStatementForm(
  BuildContext context, {
  required CreditCard card,
  required CardStatement statement,
  required List<Account> accounts,
}) => showSidePanel<void>(
  context,
  title: 'Pagar fatura · ${card.name}',
  width: 420,
  body: _PayStatementForm(card: card, statement: statement, accounts: accounts),
);

class _PayStatementForm extends ConsumerStatefulWidget {
  const _PayStatementForm({
    required this.card,
    required this.statement,
    required this.accounts,
  });

  final CreditCard card;
  final CardStatement statement;
  final List<Account> accounts;

  @override
  ConsumerState<_PayStatementForm> createState() => _PayStatementFormState();
}

class _PayStatementFormState extends ConsumerState<_PayStatementForm> {
  final _formKey = GlobalKey<FormState>();
  late String? _accountId = _initialAccountId();
  late Money? _amount = widget.statement.remaining;
  late DateTime? _date = ref.read(clockProvider)();
  Map<StatementPaymentField, String> _problems = const {};
  String? _saveError;
  bool _isSaving = false;

  /// A conta que paga a fatura, se ela ainda existir.
  String? _initialAccountId() {
    final preferred = widget.card.paymentAccountId;
    final isKnown = widget.accounts.any((account) => account.id == preferred);
    return isKnown ? preferred : null;
  }

  StatementPaymentDraft _draft() => StatementPaymentDraft(
    cardId: widget.card.id,
    statementMonth: widget.statement.cycle.month,
    accountId: _accountId,
    amount: _amount,
    date: _date,
  );

  Future<void> _submit() async {
    final hasValidFormats = _formKey.currentState!.validate();
    final draft = _draft();
    setState(() {
      _problems = draft.problems();
      _saveError = null;
    });
    if (!hasValidFormats || _problems.isNotEmpty) return;

    setState(() => _isSaving = true);
    try {
      await ref.read(cardStatementRepositoryProvider).pay(draft);
      if (mounted) Navigator.of(context).pop();
    } on Object {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = 'Não foi possível registrar o pagamento. Tente de novo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cycle = widget.statement.cycle;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 18,
        children: [
          Text(
            'Fatura de ${Formatters.month(cycle.month)}, vence em '
            '${Formatters.date(cycle.dueDate)}. Falta pagar '
            '${Formatters.money(widget.statement.remaining)}.',
          ),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _accountId,
            decoration: InputDecoration(
              labelText: 'Paga com a conta',
              hintText: 'Escolha',
              errorText: _problems[StatementPaymentField.account],
            ),
            items: [
              for (final account in widget.accounts)
                DropdownMenuItem(
                  value: account.id,
                  child: Text(account.displayName),
                ),
            ],
            onChanged: _isSaving
                ? null
                : (accountId) => setState(() => _accountId = accountId),
          ),
          FieldPair(
            first: MoneyField(
              label: 'Valor',
              initialValue: _amount,
              enabled: !_isSaving,
              autofocus: true,
              errorText: _problems[StatementPaymentField.amount],
              onChanged: (value) => _amount = value,
              onSubmitted: _submit,
            ),
            second: DateField(
              label: 'Data',
              initialValue: _date,
              enabled: !_isSaving,
              errorText: _problems[StatementPaymentField.date],
              onChanged: (date) => _date = date,
              onSubmitted: _submit,
            ),
          ),
          const Text(
            'O pagamento não conta como gasto: a compra já entrou no mês '
            'em que foi feita.',
          ),
          FormActions(
            saveLabel: 'Pagar fatura',
            isSaving: _isSaving,
            errorMessage: _saveError,
            onSave: _submit,
          ),
        ],
      ),
    );
  }
}
