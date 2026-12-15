import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/session/repositories.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/date_field.dart';
import '../../../ui/form_actions.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/money_field.dart';
import '../../../ui/side_panel.dart';

/// Abre o painel "Movimentar": aporte, resgate ou novo saldo do
/// [investment].
Future<void> showMovementForm(
  BuildContext context, {
  required Investment investment,
  required List<Account> accounts,
}) => showSidePanel<void>(
  context,
  title: 'Movimentar · ${investment.product}',
  width: 440,
  body: _MovementForm(investment: investment, accounts: accounts),
);

class _MovementForm extends ConsumerStatefulWidget {
  const _MovementForm({required this.investment, required this.accounts});

  final Investment investment;
  final List<Account> accounts;

  @override
  ConsumerState<_MovementForm> createState() => _MovementFormState();
}

class _MovementFormState extends ConsumerState<_MovementForm> {
  late MovementKind _kind = MovementKind.contribution;
  late DateTime _date = dateOnly(ref.read(clockProvider)());
  Money? _amount;
  late String? _ledgerAccountId = _suggestedAccountId();
  bool _registersInLedger = true;
  String? _problem;
  String? _saveError;
  bool _isSaving = false;

  /// A conta da própria instituição do ativo, se ainda existir.
  String? _suggestedAccountId() {
    final accountIds = {for (final account in widget.accounts) account.id};
    if (accountIds.contains(widget.investment.accountId)) {
      return widget.investment.accountId;
    }
    return widget.accounts.isEmpty ? null : widget.accounts.first.id;
  }

  bool get _isBalanceUpdate => _kind == MovementKind.balanceUpdate;

  InvestmentMovement _movement() => InvestmentMovement(
    kind: _kind,
    amount: _amount ?? Money.zero,
    date: _isBalanceUpdate ? dateOnly(ref.read(clockProvider)()) : _date,
    ledgerAccountId: _registersInLedger ? _ledgerAccountId : null,
  );

  Future<void> _submit() async {
    final movement = _movement();
    final problem = movement.problem(widget.investment.balance);
    setState(() {
      _problem = problem;
      _saveError = null;
    });
    if (problem != null) return;

    setState(() => _isSaving = true);
    try {
      await ref
          .read(investmentRepositoryProvider)
          .registerMovement(widget.investment.id, movement);
      if (mounted) Navigator.of(context).pop();
    } on Object {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = 'Não foi possível registrar o movimento. Tente de novo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final balance = widget.investment.balance;
    final movement = _movement();
    final canPreview = movement.problem(balance) == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        DropdownButtonFormField<MovementKind>(
          isExpanded: true,
          initialValue: _kind,
          decoration: const InputDecoration(labelText: 'Tipo'),
          items: const [
            DropdownMenuItem(
              value: MovementKind.contribution,
              child: Text('Aporte (aplicar)'),
            ),
            DropdownMenuItem(
              value: MovementKind.withdrawal,
              child: Text('Resgate (retirar)'),
            ),
            DropdownMenuItem(
              value: MovementKind.balanceUpdate,
              child: Text('Atualizar rendimento'),
            ),
          ],
          onChanged: _isSaving
              ? null
              : (kind) => setState(() {
                  _kind = kind ?? _kind;
                  _problem = null;
                }),
        ),
        if (!_isBalanceUpdate)
          DateField(
            label: 'Data',
            initialValue: _date,
            enabled: !_isSaving,
            onChanged: (date) => _date = date ?? _date,
          ),
        MoneyField(
          key: ValueKey(_kind),
          label: _isBalanceUpdate ? 'Novo saldo total' : 'Valor',
          autofocus: true,
          enabled: !_isSaving,
          errorText: _problem,
          onChanged: (value) => setState(() {
            _amount = value;
            _problem = null;
          }),
          onSubmitted: _submit,
        ),
        Text(
          'Saldo atual do ativo: ${Formatters.money(balance)}.'
          '${canPreview ? ' Depois: '
                    '${Formatters.money(movement.balanceAfter(balance))}.' : ''}',
          style: AppTypography.small().copyWith(color: colors.muted),
        ),
        if (!_isBalanceUpdate && widget.accounts.isNotEmpty) ...[
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _registersInLedger,
            onChanged: _isSaving
                ? null
                : (value) => setState(() => _registersInLedger = value!),
            title: const Text('Lançar no extrato da conta'),
            subtitle: const Text(
              'Cria o lançamento em "Aplicação em investimentos" ou '
              '"Resgate de investimentos". O saldo informado da conta não '
              'muda.',
            ),
          ),
          if (_registersInLedger)
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _ledgerAccountId,
              decoration: InputDecoration(
                labelText: _kind == MovementKind.contribution
                    ? 'Conta de origem'
                    : 'Conta de destino',
              ),
              items: [
                for (final account in widget.accounts)
                  DropdownMenuItem(
                    value: account.id,
                    child: Text(
                      account.displayName,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: _isSaving
                  ? null
                  : (id) => setState(() => _ledgerAccountId = id),
            ),
        ],
        FormActions(
          saveLabel: 'Registrar',
          isSaving: _isSaving,
          errorMessage: _saveError,
          onSave: _submit,
        ),
      ],
    );
  }
}
