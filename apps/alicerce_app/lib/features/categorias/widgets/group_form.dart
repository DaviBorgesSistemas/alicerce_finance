import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/session/repositories.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/group_color_palette.dart';
import '../../../ui/form_actions.dart';
import '../../../ui/side_panel.dart';
import '../../../ui/swatch_picker.dart';
import '../category_catalog_messages.dart';

/// Tipos que uma classificação nova pode ter; a neutra é só do app.
const _creatableKinds = [
  CategoryGroupKind.expense,
  CategoryGroupKind.income,
  CategoryGroupKind.investment,
];

/// Abre o painel de nova classificação ([existing] nulo) ou de edição de
/// nome e cor. O tipo só se escolhe ao criar: os totais dos meses passados
/// dependem dele.
Future<void> showGroupForm(BuildContext context, {CategoryGroup? existing}) =>
    showSidePanel<void>(
      context,
      title: existing == null ? 'Nova classificação' : 'Editar classificação',
      width: 440,
      body: _GroupForm(existing: existing),
    );

class _GroupForm extends ConsumerStatefulWidget {
  const _GroupForm({required this.existing});

  final CategoryGroup? existing;

  @override
  ConsumerState<_GroupForm> createState() => _GroupFormState();
}

class _GroupFormState extends ConsumerState<_GroupForm> {
  late final _name = TextEditingController(text: widget.existing?.name);
  late CategoryGroupKind _kind =
      widget.existing?.kind ?? CategoryGroupKind.expense;
  late String _colorHex =
      widget.existing?.colorHex ?? GroupColorPalette.defaultHex;
  Map<CategoryGroupField, String> _problems = const {};
  String? _saveError;
  bool _isSaving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  CategoryGroupDraft get _draft =>
      CategoryGroupDraft(name: _name.text, kind: _kind, colorHex: _colorHex);

  Future<void> _submit() async {
    final draft = _draft;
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
        await catalog.createGroup(draft);
      } else {
        await catalog.updateGroup(existing.id, draft);
      }
      if (mounted) Navigator.of(context).pop();
    } on NameAlreadyUsed catch (failure) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _problems = {CategoryGroupField.name: failure.message};
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = catalogFailureMessage(
          error,
          fallback: 'Não foi possível salvar a classificação. Tente de novo.',
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final existing = widget.existing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        TextFormField(
          controller: _name,
          autofocus: true,
          enabled: !_isSaving,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: 'Nome da classificação',
            hintText: 'Ex.: Pets',
            errorText: _problems[CategoryGroupField.name],
          ),
          onFieldSubmitted: (_) => _submit(),
        ),
        if (existing == null)
          DropdownButtonFormField<CategoryGroupKind>(
            initialValue: _kind,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'Tipo',
              helperText: groupKindHelp(_kind),
              helperMaxLines: 2,
            ),
            items: [
              for (final kind in _creatableKinds)
                DropdownMenuItem(
                  value: kind,
                  child: Text(groupKindLabel(kind)),
                ),
            ],
            onChanged: _isSaving
                ? null
                : (kind) => setState(() => _kind = kind ?? _kind),
          )
        else
          Text(
            'Tipo: ${groupKindLabel(existing.kind)}. ${groupKindHelp(existing.kind)} '
            'O tipo não muda depois de criado, para os totais dos meses '
            'passados continuarem os mesmos.',
            style: AppTypography.small().copyWith(color: colors.muted),
          ),
        SwatchPicker(
          label: 'Cor',
          selectedHex: _colorHex,
          swatches: GroupColorPalette.swatches,
          enabled: !_isSaving,
          onSelected: (hex) => setState(() => _colorHex = hex),
        ),
        Text(
          'As cores sugeridas se distinguem nos gráficos do Plano, inclusive '
          'para quem tem daltonismo. Os gráficos também escrevem o nome e o '
          'valor de cada classificação.',
          style: AppTypography.small().copyWith(color: colors.muted),
        ),
        FormActions(
          saveLabel: 'Salvar classificação',
          isSaving: _isSaving,
          errorMessage: _saveError,
          onSave: _submit,
        ),
      ],
    );
  }
}
