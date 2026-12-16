import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/session/repositories.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/category_field.dart';
import '../../../ui/category_picker.dart';
import '../../../ui/form_actions.dart';
import '../../../ui/side_panel.dart';
import '../../categorias/categories_provider.dart';
import '../rule_labels.dart';

/// Abre o painel de nova regra ([existing] nulo) ou de edição.
Future<void> showRuleForm(
  BuildContext context, {
  CategorizationRule? existing,
}) => showSidePanel<void>(
  context,
  title: existing == null ? 'Nova regra' : 'Editar regra',
  width: 440,
  body: _RuleForm(existing: existing),
);

class _RuleForm extends ConsumerStatefulWidget {
  const _RuleForm({required this.existing});

  final CategorizationRule? existing;

  @override
  ConsumerState<_RuleForm> createState() => _RuleFormState();
}

class _RuleFormState extends ConsumerState<_RuleForm> {
  late final _text = TextEditingController(text: widget.existing?.pattern);
  late MatchType _matchType = widget.existing?.matchType ?? MatchType.contains;
  late String? _categoryId = widget.existing?.categoryId;
  Map<CategorizationRuleField, String> _problems = const {};
  String? _saveError;
  bool _isSaving = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  CategorizationRuleDraft get _draft => CategorizationRuleDraft(
    text: _text.text,
    matchType: _matchType,
    categoryId: _categoryId,
  );

  Future<void> _submit() async {
    final draft = _draft;
    setState(() {
      _problems = draft.problems();
      _saveError = null;
    });
    if (_problems.isNotEmpty) return;

    setState(() => _isSaving = true);
    final rules = ref.read(categorizationRuleRepositoryProvider);
    final existing = widget.existing;
    try {
      if (existing == null) {
        await rules.create(draft);
      } else {
        await rules.update(existing.id, draft);
      }
      if (mounted) Navigator.of(context).pop();
    } on RuleAlreadyExists catch (failure) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _problems = {CategorizationRuleField.text: failure.message};
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = ruleFailureMessage(
          error,
          fallback: 'Não foi possível salvar a regra. Tente de novo.',
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final options = selectableCategoryOptions(categories);
    final selected = _selectedOption(categories);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        DropdownButtonFormField<MatchType>(
          initialValue: _matchType,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: 'Se o texto do lançamento',
            helperText: matchTypeHelp(_matchType),
            helperMaxLines: 2,
          ),
          items: [
            for (final type in MatchType.values)
              DropdownMenuItem(value: type, child: Text(matchTypeLabel(type))),
          ],
          onChanged: _isSaving
              ? null
              : (type) => setState(() => _matchType = type ?? _matchType),
        ),
        TextFormField(
          controller: _text,
          autofocus: true,
          enabled: !_isSaving,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: 'Texto',
            hintText: 'Ex.: ifood',
            errorText: _problems[CategorizationRuleField.text],
          ),
          onFieldSubmitted: (_) => _submit(),
        ),
        Text(
          'Não diferencia maiúsculas nem acentos, e vale tanto para o '
          'estabelecimento quanto para a descrição do extrato.',
          style: AppTypography.small().copyWith(color: colors.muted),
        ),
        CategoryField(
          options: options,
          selected: selected,
          enabled: !_isSaving,
          emptyLabel: 'Escolher categoria',
          errorText: _problems[CategorizationRuleField.category],
          onChanged: (option) => setState(() => _categoryId = option.id),
        ),
        FormActions(
          saveLabel: 'Salvar regra',
          isSaving: _isSaving,
          errorMessage: _saveError,
          onSave: _submit,
        ),
      ],
    );
  }

  /// A categoria escolhida; uma arquivada (regra antiga) continua aparecendo
  /// até a família trocar.
  CategoryOption? _selectedOption(List<Category> categories) {
    for (final category in categories) {
      if (category.id == _categoryId) return categoryOptionOf(category);
    }
    return null;
  }
}
