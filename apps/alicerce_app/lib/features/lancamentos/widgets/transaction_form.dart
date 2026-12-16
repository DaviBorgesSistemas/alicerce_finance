import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/session/repositories.dart';
import '../../../ui/category_field.dart';
import '../../../ui/date_field.dart';
import '../../../ui/field_pair.dart';
import '../../../ui/form_actions.dart';
import '../../../ui/money_field.dart';
import '../../categorias/categories_provider.dart';
import '../../familia/people_provider.dart';
import '../lancamentos_controller.dart';
import '../lancamentos_providers.dart';
import '../payment_means_option.dart';
import 'editing_actions.dart';
import 'means_and_installments_fields.dart';
import 'merchant_and_description_fields.dart';
import 'statement_month_field.dart';
import 'subcategory_field.dart';
import 'transaction_extra_fields.dart';

/// Formulário de entrada ou saída: cadastro ([existing] nulo) ou edição.
///
/// A direção (saída ou entrada) é escolhida acima do formulário; escolher
/// uma categoria de renda ou de despesa ajusta a direção sozinho.
class TransactionForm extends ConsumerStatefulWidget {
  const TransactionForm({
    super.key,
    required this.direction,
    required this.onDirectionChanged,
    this.existing,
    this.initialDraft,
    this.onDelete,
    this.onDuplicate,
  });

  final TransactionDirection direction;
  final ValueChanged<TransactionDirection> onDirectionChanged;
  final Transaction? existing;

  /// Dados já preenchidos num cadastro novo (ex.: ao duplicar).
  final TransactionDraft? initialDraft;

  /// Ações do lançamento em edição; o painel já estará fechado.
  final VoidCallback? onDelete;
  final VoidCallback? onDuplicate;

  @override
  ConsumerState<TransactionForm> createState() => _TransactionFormState();
}

class _TransactionFormState extends ConsumerState<TransactionForm> {
  final _formKey = GlobalKey<FormState>();
  late final TransactionDraft _initial =
      widget.existing?.toDraft() ?? widget.initialDraft ?? _blankDraft();
  late Money? _amount = _initial.amount;
  late DateTime? _date = _initial.date;
  late PaymentMeans? _means = _initial.means;
  late String? _categoryId = _initial.categoryId;
  late String? _subcategoryId = _initial.subcategoryId;
  late PaymentMethod? _paymentMethod = _initial.paymentMethod;
  late String? _personId = _initial.personId;
  late int _installmentCount = _initial.installmentCount;

  /// A fatura do lançamento em edição ou a escolhida à mão. Só vale se for
  /// diferente da calculada pela data (ver [_manualStatementMonth]).
  late Month? _statementMonth = widget.existing?.statementMonth;
  late final _merchant = TextEditingController(text: _initial.merchant);
  late final _description = TextEditingController(text: _initial.description);
  late final _tags = TextEditingController(text: _initial.tags.join(', '));
  late final _notes = TextEditingController(text: _initial.notes ?? '');
  Map<TransactionField, String> _problems = const {};
  String? _saveError;
  bool _isSaving = false;

  bool get _isNew => widget.existing == null;

  @override
  void dispose() {
    _merchant.dispose();
    _description.dispose();
    _tags.dispose();
    _notes.dispose();
    super.dispose();
  }

  /// Cadastro novo: no mês atual, a data de hoje; em outro mês, o dia 1
  /// dele. A primeira conta já vem escolhida.
  TransactionDraft _blankDraft() {
    final today = ref.read(clockProvider)();
    final shownMonth = ref.read(lancamentosControllerProvider).month;
    final options = ref.read(paymentMeansOptionsProvider).value ?? const [];
    return TransactionDraft(
      direction: widget.direction,
      amount: null,
      date: shownMonth.contains(today) ? today : shownMonth.firstDay,
      means: options.isEmpty ? null : options.first.means,
    );
  }

  bool get _canBeInstallments =>
      _isNew &&
      _means is CardMeans &&
      widget.direction == TransactionDirection.expense;

  TransactionDraft _draft() => TransactionDraft(
    direction: widget.direction,
    amount: _amount,
    date: _date,
    means: _means,
    categoryId: _categoryId,
    subcategoryId: _subcategoryId,
    merchant: _merchant.text,
    description: _description.text,
    notes: _notes.text,
    paymentMethod: _paymentMethod,
    personId: _personId,
    tags: _tags.text.split(','),
    installmentCount: _canBeInstallments ? _installmentCount : 1,
    statementMonth: _manualStatementMonth(),
  );

  BillingDays? _billingDays() {
    final means = _means;
    if (means is! CardMeans) return null;
    final options = ref.read(paymentMeansOptionsProvider).value ?? const [];
    return findPaymentMeansOption(options, means)?.billingDays;
  }

  /// A fatura que a família escolheu, ou `null` quando é a que a data da
  /// compra já dá.
  Month? _manualStatementMonth() {
    final (chosen, billingDays, date) = (
      _statementMonth,
      _billingDays(),
      _date,
    );
    if (chosen == null || billingDays == null || date == null) return null;
    return chosen == billingDays.statementMonthOf(date) ? null : chosen;
  }

  void _selectCategory(Category category) {
    setState(() {
      // A subcategoria pertence à categoria em que foi escolhida.
      if (category.id != _categoryId) _subcategoryId = null;
      _categoryId = category.id;
    });
    final direction = switch (category.group.kind) {
      CategoryGroupKind.income => TransactionDirection.income,
      CategoryGroupKind.expense ||
      CategoryGroupKind.investment => TransactionDirection.expense,
      CategoryGroupKind.neutral => null,
    };
    if (direction != null) widget.onDirectionChanged(direction);
  }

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
    final existing = widget.existing;
    try {
      if (existing == null) {
        await repository.create(draft);
        controller.showMonth(Month.of(draft.date!));
      } else {
        await repository.update(existing.id, draft);
      }
      if (mounted) Navigator.of(context).pop();
    } on Object {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = 'Não foi possível salvar o lançamento. Tente de novo.';
      });
    }
  }

  /// A escolha da fatura, para lançamentos de cartão.
  Widget? _statementField() {
    final (billingDays, date) = (_billingDays(), _date);
    if (billingDays == null || date == null) return null;
    return StatementMonthField(
      automaticMonth: billingDays.statementMonthOf(date),
      manualMonth: _manualStatementMonth(),
      isInstallmentPurchase: _installmentCount > 1 && _canBeInstallments,
      enabled: !_isSaving,
      onChanged: (month) => setState(() => _statementMonth = month),
    );
  }

  @override
  Widget build(BuildContext context) {
    final options = ref.watch(paymentMeansOptionsProvider).value ?? const [];
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final people = ref.watch(peopleProvider).value ?? const [];
    final subcategories = [
      for (final subcategory
          in ref.watch(subcategoriesProvider).value ?? const <Subcategory>[])
        if (subcategory.categoryId == _categoryId) subcategory,
    ];
    final selectedCategory = categories
        .where((category) => category.id == _categoryId)
        .firstOrNull;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 18,
        children: [
          FieldPair(
            first: MoneyField(
              label: 'Valor',
              initialValue: _initial.amount,
              autofocus: true,
              enabled: !_isSaving,
              errorText: _problems[TransactionField.amount],
              // Com setState, a prévia das parcelas acompanha o valor.
              onChanged: (value) => setState(() => _amount = value),
              onSubmitted: _submit,
            ),
            second: DateField(
              label: 'Data',
              initialValue: _initial.date,
              enabled: !_isSaving,
              errorText: _problems[TransactionField.date],
              onChanged: (date) => setState(() {
                _date = date;
                _statementMonth = null;
              }),
              onSubmitted: _submit,
            ),
          ),
          CategoryField(
            options: selectableCategoryOptions(categories),
            selected: selectedCategory == null
                ? null
                : categoryOptionOf(selectedCategory),
            enabled: !_isSaving,
            onChanged: (option) => _selectCategory(
              categories.firstWhere((category) => category.id == option.id),
            ),
          ),
          SubcategoryField(
            // Recria o campo ao trocar de categoria: o valor inicial só é
            // lido na criação.
            key: ValueKey(_categoryId),
            subcategories: subcategories,
            selectedId: _subcategoryId,
            enabled: !_isSaving,
            onChanged: (id) => setState(() => _subcategoryId = id),
          ),
          MerchantAndDescriptionFields(
            merchant: _merchant,
            description: _description,
            errorText: _problems[TransactionField.text],
            onSubmitted: _submit,
            enabled: !_isSaving,
          ),
          MeansAndInstallmentsFields(
            options: options,
            means: _means,
            meansError: _problems[TransactionField.means],
            statementField: _statementField(),
            onMeansChanged: (means) => setState(() {
              _means = means;
              _statementMonth = null;
            }),
            showsInstallments: _canBeInstallments,
            installmentCount: _installmentCount,
            total: _amount,
            installmentsError: _problems[TransactionField.installments],
            onInstallmentsChanged: (count) =>
                setState(() => _installmentCount = count),
            enabled: !_isSaving,
          ),
          TransactionExtraFields(
            people: people,
            paymentMethod: _paymentMethod,
            onPaymentMethodChanged: (method) =>
                setState(() => _paymentMethod = method),
            personId: _personId,
            onPersonChanged: (id) => setState(() => _personId = id),
            tags: _tags,
            notes: _notes,
            onSubmitted: _submit,
            enabled: !_isSaving,
          ),
          FormActions(
            saveLabel: 'Salvar lançamento',
            isSaving: _isSaving,
            errorMessage: _saveError,
            onSave: _submit,
            leading: [
              EditingActions(
                itemName: 'lançamento',
                enabled: !_isSaving,
                onDelete: widget.onDelete,
                onDuplicate: widget.onDuplicate,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
