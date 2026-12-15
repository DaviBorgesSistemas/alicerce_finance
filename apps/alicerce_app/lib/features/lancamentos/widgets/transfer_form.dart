import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/session/repositories.dart';
import '../../../ui/date_field.dart';
import '../../../ui/field_pair.dart';
import '../../../ui/form_actions.dart';
import '../../../ui/money_field.dart';
import '../../../ui/notice_banner.dart';
import '../lancamentos_controller.dart';
import '../lancamentos_providers.dart';
import 'editing_actions.dart';
import 'payment_means_field.dart';

/// Transferência entre duas contas da família: cadastro ([transferId] nulo)
/// ou edição dos dois lados juntos.
class TransferForm extends ConsumerStatefulWidget {
  const TransferForm({
    super.key,
    this.transferId,
    this.initialDraft,
    this.onDelete,
  });

  final String? transferId;
  final TransferDraft? initialDraft;

  /// Exclui a transferência em edição; o painel já estará fechado.
  final VoidCallback? onDelete;

  @override
  ConsumerState<TransferForm> createState() => _TransferFormState();
}

class _TransferFormState extends ConsumerState<TransferForm> {
  final _formKey = GlobalKey<FormState>();
  late final TransferDraft _initial = widget.initialDraft ?? _blankDraft();
  late String? _fromAccountId = _initial.fromAccountId;
  late String? _toAccountId = _initial.toAccountId;
  late Money? _amount = _initial.amount;
  late DateTime? _date = _initial.date;
  late final _description = TextEditingController(
    text: widget.initialDraft == null ? '' : _initial.description,
  );
  Map<TransferField, String> _problems = const {};
  String? _saveError;
  bool _isSaving = false;

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  TransferDraft _blankDraft() {
    final today = ref.read(clockProvider)();
    final shownMonth = ref.read(lancamentosControllerProvider).month;
    return TransferDraft(
      fromAccountId: null,
      toAccountId: null,
      amount: null,
      date: shownMonth.contains(today) ? today : shownMonth.firstDay,
    );
  }

  TransferDraft _draft() => TransferDraft(
    fromAccountId: _fromAccountId,
    toAccountId: _toAccountId,
    amount: _amount,
    date: _date,
    description: _description.text,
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
    final repository = ref.read(transactionRepositoryProvider);
    final controller = ref.read(lancamentosControllerProvider.notifier);
    final transferId = widget.transferId;
    try {
      if (transferId == null) {
        await repository.createTransfer(draft);
        controller.showMonth(Month.of(draft.date!));
      } else {
        await repository.updateTransfer(transferId, draft);
      }
      if (mounted) Navigator.of(context).pop();
    } on Object {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = 'Não foi possível salvar a transferência. Tente de novo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final options = ref.watch(paymentMeansOptionsProvider).value ?? const [];
    final accounts = [
      for (final option in options)
        if (!option.isCard) option,
    ];

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 18,
        children: [
          if (accounts.length < 2)
            const NoticeBanner(
              icon: LucideIcons.info,
              message:
                  'Para transferir, cadastre pelo menos duas contas em '
                  'Contas e cartões.',
            ),
          PaymentMeansField(
            label: 'Sai da conta',
            options: accounts,
            selected: _accountMeans(_fromAccountId),
            enabled: !_isSaving,
            errorText: _problems[TransferField.from],
            onChanged: (means) => setState(() => _fromAccountId = means?.id),
          ),
          PaymentMeansField(
            label: 'Vai para a conta',
            options: accounts,
            selected: _accountMeans(_toAccountId),
            enabled: !_isSaving,
            errorText: _problems[TransferField.to],
            onChanged: (means) => setState(() => _toAccountId = means?.id),
          ),
          FieldPair(
            first: MoneyField(
              label: 'Valor',
              initialValue: _initial.amount,
              enabled: !_isSaving,
              errorText: _problems[TransferField.amount],
              onChanged: (value) => _amount = value,
              onSubmitted: _submit,
            ),
            second: DateField(
              label: 'Data',
              initialValue: _initial.date,
              enabled: !_isSaving,
              errorText: _problems[TransferField.date],
              onChanged: (date) => _date = date,
              onSubmitted: _submit,
            ),
          ),
          TextFormField(
            controller: _description,
            enabled: !_isSaving,
            onFieldSubmitted: (_) => _submit(),
            decoration: const InputDecoration(
              labelText: 'Descrição (opcional)',
              hintText: TransferDraft.defaultDescription,
              helperText: 'Não conta como gasto nem como renda.',
            ),
          ),
          FormActions(
            saveLabel: 'Salvar transferência',
            isSaving: _isSaving,
            errorMessage: _saveError,
            onSave: _submit,
            leading: [
              EditingActions(
                itemName: 'transferência',
                enabled: !_isSaving,
                onDelete: widget.onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }

  static PaymentMeans? _accountMeans(String? accountId) =>
      accountId == null ? null : AccountMeans(accountId);
}
