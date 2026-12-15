import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/session/repositories.dart';
import '../../../app/theme/app_colors.dart';
import '../../../ui/form_actions.dart';
import '../../../ui/money_field.dart';
import '../../../ui/notice_banner.dart';
import '../../../ui/side_panel.dart';
import '../../../ui/undo_snack_bar.dart';
import 'balance_history_section.dart';

/// Abre o painel de cadastro ([existing] nulo) ou edição de um ativo.
Future<void> showInvestmentForm(
  BuildContext context, {
  required List<Account> accounts,
  Investment? existing,
}) => showSidePanel<void>(
  context,
  title: existing == null ? 'Novo ativo' : 'Editar ativo',
  body: _InvestmentForm(accounts: accounts, existing: existing),
);

class _InvestmentForm extends ConsumerStatefulWidget {
  const _InvestmentForm({required this.accounts, required this.existing});

  final List<Account> accounts;
  final Investment? existing;

  @override
  ConsumerState<_InvestmentForm> createState() => _InvestmentFormState();
}

class _InvestmentFormState extends ConsumerState<_InvestmentForm> {
  final _formKey = GlobalKey<FormState>();
  late final InvestmentDraft _initial =
      widget.existing?.toDraft() ??
      InvestmentDraft(accountId: _suggestedAccountId(), product: '');
  late final _product = TextEditingController(text: _initial.product);
  late AssetClass _assetClass = _initial.assetClass;
  late AssetCategory _category = _initial.category;
  late Liquidity _liquidity = _initial.liquidity;
  late String? _accountId = _initial.accountId;
  late InvestmentGoal _goal = _initial.goal;
  late Money? _balance = _initial.balance;
  Map<InvestmentField, String> _problems = const {};
  String? _saveError;
  bool _isSaving = false;

  /// A primeira conta do tipo investimento; sem ela, a primeira conta.
  String? _suggestedAccountId() {
    final accounts = widget.accounts;
    if (accounts.isEmpty) return null;
    return accounts
        .firstWhere(
          (account) => account.type == AccountType.investment,
          orElse: () => accounts.first,
        )
        .id;
  }

  @override
  void dispose() {
    _product.dispose();
    super.dispose();
  }

  InvestmentDraft _draft() => InvestmentDraft(
    accountId: _accountId,
    product: _product.text,
    assetClass: _assetClass,
    category: _category,
    liquidity: _liquidity,
    goal: _goal,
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
    final repository = ref.read(investmentRepositoryProvider);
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
        _saveError = 'Não foi possível salvar o ativo. Tente de novo.';
      });
    }
  }

  /// Exclui na hora e oferece "Desfazer", em vez de pedir confirmação.
  Future<void> _delete(Investment investment) async {
    final repository = ref.read(investmentRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await repository.delete(investment.id);
    } on Object {
      if (mounted) {
        setState(() => _saveError = 'Não foi possível excluir o ativo.');
      }
      return;
    }
    navigator.pop();
    showUndoSnackBarOn(
      messenger,
      message: '${investment.product} excluído da carteira.',
      onUndo: () => repository.restore(investment.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    if (widget.accounts.isEmpty) {
      return const NoticeBanner(
        icon: LucideIcons.info,
        message:
            'Cadastre a conta ou a corretora onde o dinheiro está em '
            'Contas e cartões antes de cadastrar um ativo.',
      );
    }
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 18,
        children: [
          TextFormField(
            controller: _product,
            autofocus: true,
            enabled: !_isSaving,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Produto',
              hintText: 'Ex.: CDB 110% CDI',
              errorText: _problems[InvestmentField.product],
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Expanded(
                child: _EnumDropdown<AssetClass>(
                  label: 'Classe',
                  value: _assetClass,
                  values: AssetClass.values,
                  labelOf: (value) => value.label,
                  enabled: !_isSaving,
                  onChanged: (value) => setState(() => _assetClass = value),
                ),
              ),
              Expanded(
                child: _EnumDropdown<AssetCategory>(
                  label: 'Categoria',
                  value: _category,
                  values: AssetCategory.values,
                  labelOf: (value) => value.label,
                  enabled: !_isSaving,
                  onChanged: (value) => setState(() => _category = value),
                ),
              ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Expanded(
                child: _EnumDropdown<Liquidity>(
                  label: 'Liquidez',
                  value: _liquidity,
                  values: Liquidity.values,
                  labelOf: (value) => value.label,
                  enabled: !_isSaving,
                  onChanged: (value) => setState(() => _liquidity = value),
                ),
              ),
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _accountId,
                  decoration: InputDecoration(
                    labelText: 'Instituição',
                    errorText: _problems[InvestmentField.account],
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
                      : (id) => setState(() => _accountId = id),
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
                  enabled: !_isSaving,
                  errorText: _problems[InvestmentField.balance],
                  onChanged: (value) => _balance = value,
                  onSubmitted: _submit,
                ),
              ),
              Expanded(
                child: _EnumDropdown<InvestmentGoal>(
                  label: 'Objetivo',
                  value: _goal,
                  values: InvestmentGoal.values,
                  labelOf: (value) => value.label,
                  enabled: !_isSaving,
                  onChanged: (value) => setState(() => _goal = value),
                ),
              ),
            ],
          ),
          if (existing != null) ...[
            Divider(color: context.colors.line),
            BalanceHistorySection(investmentId: existing.id),
          ],
          FormActions(
            saveLabel: 'Salvar ativo',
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

/// Caixa de escolha de um valor de enum.
class _EnumDropdown<T extends Enum> extends StatelessWidget {
  const _EnumDropdown({
    required this.label,
    required this.value,
    required this.values,
    required this.labelOf,
    required this.enabled,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<T> values;
  final String Function(T value) labelOf;
  final bool enabled;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<T>(
    isExpanded: true,
    initialValue: value,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final item in values)
        DropdownMenuItem(
          value: item,
          child: Text(labelOf(item), overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: enabled
        ? (selected) {
            if (selected != null) onChanged(selected);
          }
        : null,
  );
}
