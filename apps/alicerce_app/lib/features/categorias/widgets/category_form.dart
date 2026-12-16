import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/session/repositories.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/form_actions.dart';
import '../../../ui/hex_color.dart';
import '../../../ui/side_panel.dart';
import '../categories_provider.dart';
import '../category_catalog_actions.dart';
import '../category_catalog_messages.dart';
import 'icon_choice_grid.dart';
import 'subcategory_section.dart';

/// Abre o painel de nova categoria (com [initialGroupId], a classificação
/// onde o botão "Categoria" foi tocado) ou de edição de [existing].
Future<void> showCategoryForm(
  BuildContext context, {
  Category? existing,
  String? initialGroupId,
}) => showSidePanel<void>(
  context,
  title: existing == null ? 'Nova categoria' : 'Editar categoria',
  width: 480,
  body: _CategoryForm(existing: existing, initialGroupId: initialGroupId),
);

class _CategoryForm extends ConsumerStatefulWidget {
  const _CategoryForm({required this.existing, required this.initialGroupId});

  final Category? existing;
  final String? initialGroupId;

  @override
  ConsumerState<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends ConsumerState<_CategoryForm> {
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _description = TextEditingController(
    text: widget.existing?.description,
  );
  late String _groupId =
      widget.existing?.group.id ?? widget.initialGroupId ?? '';
  late String _iconName =
      widget.existing?.iconName ?? CategoryDraft.defaultIconName;
  Map<CategoryDraftField, String> _problems = const {};
  String? _saveError;
  bool _isSaving = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit(List<CategoryGroup> groups) async {
    final draft = CategoryDraft(
      name: _name.text,
      groupId: _groupId.isEmpty && groups.isNotEmpty
          ? groups.first.id
          : _groupId,
      description: _description.text,
      iconName: _iconName,
    );
    setState(() {
      _problems = draft.problems();
      _saveError = null;
    });
    if (_problems.isNotEmpty) return;

    setState(() => _isSaving = true);
    final catalog = ref.read(categoryCatalogRepositoryProvider);
    final existing = widget.existing;
    try {
      if (existing == null) {
        await catalog.createCategory(draft);
      } else {
        await catalog.updateCategory(existing.id, draft);
      }
      if (mounted) Navigator.of(context).pop();
    } on NameAlreadyUsed catch (failure) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _problems = {CategoryDraftField.name: failure.message};
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = catalogFailureMessage(
          error,
          fallback: 'Não foi possível salvar a categoria. Tente de novo.',
        );
      });
    }
  }

  /// Arquiva na hora e oferece "Desfazer", em vez de pedir confirmação.
  Future<void> _toggleArchived(Category category) async {
    final actions = CategoryCatalogActions(context, ref);
    final navigator = Navigator.of(context);
    await actions.setCategoryArchived(
      category,
      isArchived: !category.isArchived,
    );
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final existing = widget.existing;
    final groups = [
      for (final group
          in ref.watch(categoryGroupsProvider).value ?? const <CategoryGroup>[])
        if (group.acceptsFamilyCategories) group,
    ];
    final selectedGroup = groups.where((group) => group.id == _groupId);
    final iconColor = selectedGroup.isEmpty
        ? colors.forest3
        : colorFromHex(selectedGroup.first.colorHex);
    final isManagedByApp = existing?.isManagedByApp ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        TextFormField(
          controller: _name,
          autofocus: true,
          enabled: !_isSaving,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: 'Nome da categoria',
            hintText: 'Ex.: Veterinário',
            errorText: _problems[CategoryDraftField.name],
          ),
        ),
        if (isManagedByApp)
          Text(
            'O Alicerce usa esta categoria nas transferências, faturas e '
            'investimentos: ela fica na classificação ${existing!.group.name} '
            'e não pode ser arquivada.',
            style: AppTypography.small().copyWith(color: colors.muted),
          )
        else
          DropdownButtonFormField<String>(
            // Recria o campo quando as classificações terminam de carregar:
            // o valor inicial só é lido na criação.
            key: ValueKey(groups.length),
            isExpanded: true,
            initialValue: groups.any((group) => group.id == _groupId)
                ? _groupId
                : null,
            decoration: InputDecoration(
              labelText: 'Classificação',
              errorText: _problems[CategoryDraftField.group],
              helperText: existing == null
                  ? null
                  : 'Mudar de classificação leva os lançamentos junto e '
                        'muda os totais dos relatórios.',
              helperMaxLines: 2,
            ),
            items: [
              for (final group in groups)
                DropdownMenuItem(value: group.id, child: Text(group.name)),
            ],
            onChanged: _isSaving
                ? null
                : (id) => setState(() => _groupId = id ?? _groupId),
          ),
        TextFormField(
          controller: _description,
          enabled: !_isSaving,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: 'Descrição',
            hintText: 'Ex.: Consultas, vacinas, ração',
            errorText: _problems[CategoryDraftField.description],
          ),
          onFieldSubmitted: (_) => _submit(groups),
        ),
        IconChoiceGrid(
          selectedName: _iconName,
          color: iconColor,
          enabled: !_isSaving,
          onSelected: (name) => setState(() => _iconName = name),
        ),
        if (existing != null) SubcategorySection(category: existing),
        if (existing == null)
          Text(
            'Salve a categoria para cadastrar as subcategorias dela.',
            style: AppTypography.small().copyWith(color: colors.muted),
          ),
        FormActions(
          saveLabel: 'Salvar categoria',
          isSaving: _isSaving,
          errorMessage: _saveError,
          onSave: () => _submit(groups),
          leading: [
            if (existing != null && !isManagedByApp)
              TextButton.icon(
                onPressed: _isSaving ? null : () => _toggleArchived(existing),
                icon: Icon(
                  existing.isArchived
                      ? LucideIcons.archiveRestore
                      : LucideIcons.archive,
                  size: 16,
                ),
                label: Text(existing.isArchived ? 'Desarquivar' : 'Arquivar'),
              ),
          ],
        ),
      ],
    );
  }
}
