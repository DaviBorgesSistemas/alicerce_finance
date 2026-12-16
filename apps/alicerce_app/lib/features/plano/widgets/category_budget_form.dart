import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/session/repositories.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/field_pair.dart';
import '../../../ui/form_actions.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/money_field.dart';
import '../../../ui/side_panel.dart';
import '../../../ui/skeleton_lines.dart';
import '../../categorias/categories_provider.dart';
import '../plano_controller.dart';
import '../plano_providers.dart';

/// Abre o painel de média e meta mensais de uma categoria (PLA-13 e clique
/// no nome da meta). Se a categoria tem subcategorias, dá para detalhar a
/// média e a meta de cada uma (PLA-14, ADR 0013).
Future<void> showCategoryBudgetForm(
  BuildContext context, {
  required Category category,
  required BudgetValues current,
}) => showSidePanel<void>(
  context,
  title: category.name,
  width: 460,
  body: _CategoryBudgetForm(category: category, current: current),
);

/// Espera os dados das subcategorias e entrega o editor com eles prontos:
/// o editor só lê o valor inicial dos campos uma vez.
class _CategoryBudgetForm extends ConsumerWidget {
  const _CategoryBudgetForm({required this.category, required this.current});

  final Category category;
  final BudgetValues current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentMonth = ref.watch(
      planoControllerProvider.select((view) => view.currentMonth),
    );
    final subcategories = ref.watch(subcategoriesProvider);
    final history = ref.watch(subcategoryBudgetHistoryProvider);
    final spending = ref.watch(
      subcategorySpendingProvider((from: currentMonth, to: currentMonth)),
    );
    if (subcategories.hasError || history.hasError || spending.hasError) {
      return const Text(
        'Não foi possível carregar as subcategorias. Feche e abra de novo.',
      );
    }
    if (!subcategories.hasValue || !history.hasValue || !spending.hasValue) {
      return const SkeletonLines();
    }

    final subValues = history.requireValue;
    final budgetable = [
      for (final subcategory in subcategories.requireValue)
        if (subcategory.categoryId == category.id &&
            (!subcategory.isArchived ||
                !subValues.valuesIn(subcategory.id, currentMonth).isZero))
          subcategory,
    ];
    return _BudgetEditor(
      category: category,
      current: current,
      currentMonth: currentMonth,
      subcategories: budgetable,
      subcategoryValues: {
        for (final subcategory in budgetable)
          subcategory.id: subValues.valuesIn(subcategory.id, currentMonth),
      },
      subcategorySpending: spending.requireValue,
    );
  }
}

class _BudgetEditor extends ConsumerStatefulWidget {
  const _BudgetEditor({
    required this.category,
    required this.current,
    required this.currentMonth,
    required this.subcategories,
    required this.subcategoryValues,
    required this.subcategorySpending,
  });

  final Category category;
  final BudgetValues current;
  final Month currentMonth;

  /// As subcategorias que podem ter valor: as ativas e as arquivadas que
  /// ainda têm.
  final List<Subcategory> subcategories;
  final Map<String, BudgetValues> subcategoryValues;
  final Map<String, Money> subcategorySpending;

  @override
  ConsumerState<_BudgetEditor> createState() => _BudgetEditorState();
}

class _BudgetEditorState extends ConsumerState<_BudgetEditor> {
  final _formKey = GlobalKey<FormState>();
  late Money? _average = widget.current.average;
  late Money? _goal = widget.current.goal;

  /// Detalhando por subcategoria: a categoria vale a soma delas.
  late bool _isBySubcategory = widget.subcategoryValues.values.any(
    (values) => !values.isZero,
  );
  late final Map<String, Money?> _subcategoryAverages = {
    for (final MapEntry(:key, :value) in widget.subcategoryValues.entries)
      key: value.average,
  };
  late final Map<String, Money?> _subcategoryGoals = {
    for (final MapEntry(:key, :value) in widget.subcategoryValues.entries)
      key: value.goal,
  };
  String? _saveError;
  bool _isSaving = false;

  BudgetValues get _subcategoryTotal => BudgetValues(
    average: _sum(_subcategoryAverages.values),
    goal: _sum(_subcategoryGoals.values),
  );

  static Money _sum(Iterable<Money?> amounts) => amounts.fold(
    Money.zero,
    (total, amount) => total + (amount ?? Money.zero),
  );

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _saveError = null;
    });
    try {
      if (_isBySubcategory) {
        await _saveBySubcategory();
      } else {
        await ref.read(budgetRepositoryProvider).save(widget.currentMonth, [
          CategoryBudgetDraft(
            categoryId: widget.category.id,
            values: BudgetValues(
              average: _average ?? Money.zero,
              goal: _goal ?? Money.zero,
            ),
          ),
        ]);
      }
      if (mounted) Navigator.of(context).pop();
    } on Object {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = 'Não foi possível salvar a meta. Tente de novo.';
      });
    }
  }

  Future<void> _saveBySubcategory() => ref
      .read(subcategoryBudgetRepositoryProvider)
      .save(
        widget.currentMonth,
        categoryId: widget.category.id,
        drafts: [
          for (final subcategory in widget.subcategories)
            SubcategoryBudgetDraft(
              subcategoryId: subcategory.id,
              values: BudgetValues(
                average: _subcategoryAverages[subcategory.id] ?? Money.zero,
                goal: _subcategoryGoals[subcategory.id] ?? Money.zero,
              ),
            ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final canDetail = widget.subcategories.isNotEmpty;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 18,
        children: [
          if (_isBySubcategory)
            ..._subcategoryFields(colors)
          else
            ..._categoryFields(canDetail: canDetail, colors: colors),
          Text(
            'Vale a partir de ${Formatters.month(widget.currentMonth)}; os '
            'meses anteriores não mudam. Aceita contas, como 20*21 (marmita × '
            'dias úteis). ${_zeroingHint()}',
          ),
          FormActions(
            saveLabel: 'Salvar meta',
            isSaving: _isSaving,
            errorMessage: _saveError,
            onSave: _submit,
          ),
        ],
      ),
    );
  }

  String _zeroingHint() => _isBySubcategory
      ? 'Zere todas as subcategorias para voltar a informar um valor só ou '
            'tirar a categoria do plano.'
      : 'Zere os dois valores para tirar a categoria do plano.';

  List<Widget> _categoryFields({
    required bool canDetail,
    required AppColors colors,
  }) => [
    FieldPair(
      first: MoneyField(
        label: 'Valor médio mensal',
        initialValue: widget.current.average,
        isRequired: false,
        acceptsArithmetic: true,
        autofocus: true,
        onChanged: (value) => _average = value,
        onSubmitted: _submit,
      ),
      second: MoneyField(
        label: 'Meta mensal',
        initialValue: widget.current.goal,
        isRequired: false,
        acceptsArithmetic: true,
        onChanged: (value) => _goal = value,
        onSubmitted: _submit,
      ),
    ),
    if (canDetail)
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: _isSaving
              ? null
              : () => setState(() => _isBySubcategory = true),
          child: const Text('Detalhar por subcategoria'),
        ),
      ),
  ];

  List<Widget> _subcategoryFields(AppColors colors) => [
    Text(
      'A média e a meta de ${widget.category.name} são a soma das '
      'subcategorias.',
      style: AppTypography.body().copyWith(color: colors.ink2),
    ),
    for (final subcategory in widget.subcategories)
      _SubcategoryBudgetFields(
        key: ValueKey(subcategory.id),
        subcategory: subcategory,
        values: widget.subcategoryValues[subcategory.id]!,
        spent: widget.subcategorySpending[subcategory.id] ?? Money.zero,
        month: widget.currentMonth,
        onAverageChanged: (value) =>
            setState(() => _subcategoryAverages[subcategory.id] = value),
        onGoalChanged: (value) =>
            setState(() => _subcategoryGoals[subcategory.id] = value),
        onSubmitted: _submit,
      ),
    _TotalLine(total: _subcategoryTotal),
  ];
}

/// Média e meta de uma subcategoria, com o gasto do mês ao lado do nome.
class _SubcategoryBudgetFields extends StatelessWidget {
  const _SubcategoryBudgetFields({
    super.key,
    required this.subcategory,
    required this.values,
    required this.spent,
    required this.month,
    required this.onAverageChanged,
    required this.onGoalChanged,
    required this.onSubmitted,
  });

  final Subcategory subcategory;
  final BudgetValues values;
  final Money spent;
  final Month month;
  final ValueChanged<Money?> onAverageChanged;
  final ValueChanged<Money?> onGoalChanged;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                subcategory.isArchived
                    ? '${subcategory.name} (arquivada)'
                    : subcategory.name,
                style: AppTypography.body(weight: FontWeight.w700),
              ),
            ),
            Text(
              'Gasto em ${Formatters.monthName(month)}: '
              '${Formatters.money(spent)}',
              style: AppTypography.small().copyWith(color: colors.muted),
            ),
          ],
        ),
        FieldPair(
          first: MoneyField(
            label: 'Média de ${subcategory.name}',
            initialValue: values.average,
            isRequired: false,
            acceptsArithmetic: true,
            onChanged: onAverageChanged,
            onSubmitted: onSubmitted,
          ),
          second: MoneyField(
            label: 'Meta de ${subcategory.name}',
            initialValue: values.goal,
            isRequired: false,
            acceptsArithmetic: true,
            onChanged: onGoalChanged,
            onSubmitted: onSubmitted,
          ),
        ),
      ],
    );
  }
}

/// A soma que a categoria passa a valer, atualizada enquanto se digita.
class _TotalLine extends StatelessWidget {
  const _TotalLine({required this.total});

  final BudgetValues total;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      liveRegion: true,
      child: Text(
        'Total da categoria: média ${Formatters.money(total.average)} · '
        'meta ${Formatters.money(total.goal)}',
        style: AppTypography.body(
          weight: FontWeight.w700,
        ).copyWith(color: colors.ink),
      ),
    );
  }
}
