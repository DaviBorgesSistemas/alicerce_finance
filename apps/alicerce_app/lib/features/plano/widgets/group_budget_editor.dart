import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/session/repositories.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/category_bubble.dart';
import '../../../ui/form_actions.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/hex_color.dart';
import '../../../ui/money_field.dart';
import '../../../ui/side_panel.dart';
import '../../categorias/categories_provider.dart';
import '../plano_controller.dart';
import '../plano_providers.dart';

/// Abre "Médias e metas · {classificação}" (PLA-07): média e meta de todas
/// as categorias da classificação de uma vez, em valores mensais ou anuais.
Future<void> showGroupBudgetEditor(
  BuildContext context, {
  required CategoryGroup group,
  required CurrentPlan plan,
}) => showSidePanel<void>(
  context,
  title: 'Médias e metas · ${group.name}',
  width: 720,
  body: _GroupBudgetEditor(group: group, plan: plan),
);

class _GroupBudgetEditor extends ConsumerStatefulWidget {
  const _GroupBudgetEditor({required this.group, required this.plan});

  final CategoryGroup group;
  final CurrentPlan plan;

  @override
  ConsumerState<_GroupBudgetEditor> createState() => _GroupBudgetEditorState();
}

class _GroupBudgetEditorState extends ConsumerState<_GroupBudgetEditor> {
  final _formKey = GlobalKey<FormState>();
  late final List<Category> _categories = _sortedByAverage();

  /// Valores digitados, no período escolhido; `null` = campo vazio ou
  /// inválido.
  late final Map<String, Money?> _averages = {
    for (final category in _categories)
      category.id: widget.plan.valuesOf(category.id).average,
  };
  late final Map<String, Money?> _goals = {
    for (final category in _categories)
      category.id: widget.plan.valuesOf(category.id).goal,
  };
  var _period = PlanPeriod.monthly;
  String? _saveError;
  bool _isSaving = false;

  List<Category> _sortedByAverage() =>
      widget.plan.categoriesOf(widget.group)..sort(
        (a, b) => widget.plan
            .valuesOf(b.id)
            .average
            .compareTo(widget.plan.valuesOf(a.id).average),
      );

  /// Converte o que já foi digitado para o outro período.
  void _switchPeriod(PlanPeriod period) {
    if (period == _period) return;
    Money? convert(Money? value) =>
        value == null ? null : period.fromMonthly(_period.toMonthly(value));
    setState(() {
      for (final id in _averages.keys) {
        _averages[id] = convert(_averages[id]);
        _goals[id] = convert(_goals[id]);
      }
      _period = period;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final drafts = [
      for (final category in _categories)
        // A soma das subcategorias manda; ela é editada pelas subcategorias.
        if (!widget.plan.isBudgetedBySubcategory(category.id))
          CategoryBudgetDraft(
            categoryId: category.id,
            values: BudgetValues(
              average: _period.toMonthly(_averages[category.id] ?? Money.zero),
              goal: _period.toMonthly(_goals[category.id] ?? Money.zero),
            ),
          ),
    ];
    setState(() {
      _isSaving = true;
      _saveError = null;
    });
    try {
      final month = ref.read(planoControllerProvider).currentMonth;
      await ref.read(budgetRepositoryProvider).save(month, drafts);
      if (mounted) Navigator.of(context).pop();
    } on Object {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = 'Não foi possível salvar as médias. Tente de novo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentMonth = ref.watch(
      planoControllerProvider.select((view) => view.currentMonth),
    );
    final maxAverage = _averages.values.whereType<Money>().fold(
      Money.zero,
      (largest, value) => value > largest ? value : largest,
    );
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Text(
            'Informe o valor típico de cada categoria e, se quiser, uma meta '
            'menor para economizar. Vale a partir de '
            '${Formatters.month(currentMonth)}; os meses anteriores não '
            'mudam. Os campos aceitam contas, como 20*21.',
          ),
          SegmentedButton<PlanPeriod>(
            segments: const [
              ButtonSegment(value: PlanPeriod.monthly, label: Text('Mensal')),
              ButtonSegment(value: PlanPeriod.annual, label: Text('Anual')),
            ],
            selected: {_period},
            showSelectedIcon: false,
            onSelectionChanged: (selection) => _switchPeriod(selection.single),
          ),
          for (final category in _categories)
            _CategoryBudgetRow(
              // A chave muda com o período para o campo reler o valor
              // convertido.
              key: ValueKey('${category.id}-${_period.name}'),
              category: category,
              average: _averages[category.id],
              goal: _goals[category.id],
              isFromSubcategories: widget.plan.isBudgetedBySubcategory(
                category.id,
              ),
              maxAverage: maxAverage,
              onAverageChanged: (value) => _averages[category.id] = value,
              onGoalChanged: (value) => _goals[category.id] = value,
              onSubmitted: _submit,
            ),
          FormActions(
            saveLabel: 'Salvar médias',
            isSaving: _isSaving,
            errorMessage: _saveError,
            onSave: _submit,
          ),
        ],
      ),
    );
  }
}

/// Uma categoria do editor: nome, descrição, barra proporcional à média e
/// os campos de média e meta.
class _CategoryBudgetRow extends StatelessWidget {
  const _CategoryBudgetRow({
    super.key,
    required this.category,
    required this.average,
    required this.goal,
    required this.isFromSubcategories,
    required this.maxAverage,
    required this.onAverageChanged,
    required this.onGoalChanged,
    required this.onSubmitted,
  });

  final Category category;
  final Money? average;
  final Money? goal;

  /// Média e meta são a soma das subcategorias: só leitura aqui (PLA-14).
  final bool isFromSubcategories;
  final Money maxAverage;
  final ValueChanged<Money?> onAverageChanged;
  final ValueChanged<Money?> onGoalChanged;
  final VoidCallback onSubmitted;

  static const _fieldWidth = 150.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final average = this.average;
    final barFraction = average == null || !maxAverage.isPositive
        ? 0.0
        : average.cents / maxAverage.cents;
    return Row(
      spacing: 12,
      children: [
        CategoryBubble(category: categoryOptionOf(category)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(
                category.name,
                style: AppTypography.body(weight: FontWeight.w700),
              ),
              if (category.description.isNotEmpty)
                Text(
                  category.description,
                  style: AppTypography.small().copyWith(color: colors.muted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              const SizedBox(height: 4),
              ExcludeSemantics(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    minHeight: 5,
                    value: barFraction.clamp(0.0, 1.0),
                    color: colorFromHex(category.group.colorHex),
                    backgroundColor: colors.surface3,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (isFromSubcategories)
          SizedBox(
            width: _fieldWidth * 2 + 12,
            child: _SumOfSubcategories(average: average, goal: goal),
          )
        else ...[
          SizedBox(
            width: _fieldWidth,
            child: Semantics(
              label: category.name,
              child: MoneyField(
                label: 'Média',
                initialValue: average,
                isRequired: false,
                acceptsArithmetic: true,
                onChanged: onAverageChanged,
                onSubmitted: onSubmitted,
              ),
            ),
          ),
          SizedBox(
            width: _fieldWidth,
            child: Semantics(
              label: category.name,
              child: MoneyField(
                label: 'Meta',
                initialValue: goal,
                isRequired: false,
                acceptsArithmetic: true,
                onChanged: onGoalChanged,
                onSubmitted: onSubmitted,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Mostra a média e a meta de uma categoria que vêm das subcategorias, sem
/// campo para digitar, e diz onde mudá-las.
class _SumOfSubcategories extends StatelessWidget {
  const _SumOfSubcategories({required this.average, required this.goal});

  final Money? average;
  final Money? goal;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Text(
          'Média ${Formatters.money(average ?? Money.zero)} · '
          'Meta ${Formatters.money(goal ?? Money.zero)}',
          style: AppTypography.small(
            weight: FontWeight.w700,
          ).copyWith(color: colors.ink2),
        ),
        Text(
          'Soma das subcategorias. Mude pelo nome da categoria nas metas.',
          style: AppTypography.small().copyWith(color: colors.muted),
        ),
      ],
    );
  }
}
