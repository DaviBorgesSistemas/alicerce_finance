import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../ui/app_card.dart';
import '../../../ui/category_picker.dart';
import '../../../ui/empty_state.dart';
import '../../../ui/load_error.dart';
import '../../../ui/skeleton_lines.dart';
import '../../categorias/categories_provider.dart';
import '../rule_actions.dart';
import '../rules_providers.dart';
import 'rule_form.dart';
import 'rule_row.dart';

/// O corpo da tela: carregando, erro, vazio ou a lista de regras, com um
/// filtro por texto.
class RulesContent extends ConsumerStatefulWidget {
  const RulesContent({super.key});

  @override
  ConsumerState<RulesContent> createState() => _RulesContentState();
}

class _RulesContentState extends ConsumerState<RulesContent> {
  final _filter = TextEditingController();

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  void _retry() {
    ref
      ..invalidate(categorizationRulesProvider)
      ..invalidate(categoriesProvider);
  }

  @override
  Widget build(BuildContext context) {
    final rules = ref.watch(categorizationRulesProvider);
    final categories = ref.watch(categoriesProvider);
    if (rules.hasError || categories.hasError) {
      return AppCard(
        child: LoadError(
          message: 'Não foi possível carregar as regras.',
          onRetry: _retry,
        ),
      );
    }
    final loadedRules = rules.value;
    final loadedCategories = categories.value;
    if (loadedRules == null || loadedCategories == null) {
      return const AppCard(child: SkeletonLines());
    }
    if (loadedRules.isEmpty) return const _NoRules();
    return _RuleList(
      rules: loadedRules,
      categories: loadedCategories,
      filter: _filter,
    );
  }
}

class _NoRules extends StatelessWidget {
  const _NoRules();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: EmptyState(
        icon: LucideIcons.wandSparkles,
        message:
            'Nenhuma regra ainda. Com uma regra, o que você importa já '
            'chega categorizado. Ex.: "contém ifood" vai para Restaurantes.',
        action: FilledButton.icon(
          onPressed: () => showRuleForm(context),
          icon: const Icon(LucideIcons.plus, size: 18),
          label: const Text('Nova regra'),
        ),
      ),
    );
  }
}

class _RuleList extends ConsumerStatefulWidget {
  const _RuleList({
    required this.rules,
    required this.categories,
    required this.filter,
  });

  final List<CategorizationRule> rules;
  final List<Category> categories;
  final TextEditingController filter;

  @override
  ConsumerState<_RuleList> createState() => _RuleListState();
}

class _RuleListState extends ConsumerState<_RuleList> {
  @override
  void initState() {
    super.initState();
    widget.filter.addListener(_onFilterChanged);
  }

  @override
  void dispose() {
    widget.filter.removeListener(_onFilterChanged);
    super.dispose();
  }

  void _onFilterChanged() => setState(() {});

  List<CategorizationRule> get _visibleRules {
    final searchKey = normalizeForSearch(widget.filter.text);
    if (searchKey.isEmpty) return widget.rules;
    return [
      for (final rule in widget.rules)
        if (rule.pattern.contains(searchKey) ||
            normalizeForSearch(_categoryNameOf(rule)).contains(searchKey))
          rule,
    ];
  }

  String _categoryNameOf(CategorizationRule rule) {
    for (final category in widget.categories) {
      if (category.id == rule.categoryId) return category.name;
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final visibleRules = _visibleRules;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          TextField(
            controller: widget.filter,
            decoration: const InputDecoration(
              labelText: 'Filtrar regras',
              hintText: 'Texto ou categoria',
              prefixIcon: Icon(LucideIcons.search, size: 18),
            ),
          ),
          if (visibleRules.isEmpty)
            EmptyState(
              icon: LucideIcons.searchX,
              message: 'Nenhuma regra com "${widget.filter.text.trim()}".',
              action: OutlinedButton(
                onPressed: widget.filter.clear,
                child: const Text('Limpar filtro'),
              ),
            )
          else
            for (final rule in visibleRules)
              RuleRow(
                key: ValueKey(rule.id),
                rule: rule,
                category: _optionOf(rule),
                onEdit: () => showRuleForm(context, existing: rule),
                onDelete: () => deleteRule(context, ref, rule),
              ),
        ],
      ),
    );
  }

  CategoryOption? _optionOf(CategorizationRule rule) {
    for (final category in widget.categories) {
      if (category.id == rule.categoryId) return categoryOptionOf(category);
    }
    return null;
  }
}
