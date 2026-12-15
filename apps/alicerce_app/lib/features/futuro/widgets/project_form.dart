import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/session/repositories.dart';
import '../../../app/theme/app_colors.dart';
import '../../../ui/date_field.dart';
import '../../../ui/form_actions.dart';
import '../../../ui/money_field.dart';
import '../../../ui/side_panel.dart';
import '../../../ui/undo_snack_bar.dart';
import '../../agenda/agenda_providers.dart';
import '../futuro_providers.dart';

/// Abre o painel de cadastro ([existing] nulo) ou de edição de um projeto.
Future<void> showProjectForm(BuildContext context, {Project? existing}) =>
    showSidePanel<void>(
      context,
      title: existing == null ? 'Novo projeto' : 'Editar projeto',
      width: 440,
      body: _ProjectForm(existing: existing),
    );

class _ProjectForm extends ConsumerStatefulWidget {
  const _ProjectForm({required this.existing});

  final Project? existing;

  @override
  ConsumerState<_ProjectForm> createState() => _ProjectFormState();
}

class _ProjectFormState extends ConsumerState<_ProjectForm> {
  static const _missingDateMessage =
      'Informe a data prevista no formato 13/12/2026.';

  final _formKey = GlobalKey<FormState>();
  late final ProjectDraft _initial =
      widget.existing?.toDraft() ??
      ProjectDraft(name: '', targetDate: _oneYearFromToday());
  late final _name = TextEditingController(text: _initial.name);
  late String? _categoryId = _initial.categoryId;
  late ProjectPriority _priority = _initial.priority;
  late DateTime? _targetDate = _initial.targetDate;
  late Money? _target = _initial.target;
  late Money? _allocated = _initial.allocated;
  late bool _isActive = _initial.isActive;
  Map<ProjectField, String> _problems = const {};
  bool _isDateMissing = false;
  String? _saveError;
  bool _isSaving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// Um projeto novo começa com a data daqui a um ano, para a família só
  /// ajustar.
  DateTime _oneYearFromToday() {
    final today = ref.read(todayProvider);
    return DateTime(today.year + 1, today.month);
  }

  ProjectDraft _draft(DateTime targetDate) => ProjectDraft(
    name: _name.text,
    categoryId: _categoryId,
    targetDate: targetDate,
    priority: _priority,
    target: _target ?? Money.zero,
    allocated: _allocated ?? Money.zero,
    isActive: _isActive,
  );

  Future<void> _submit() async {
    final hasValidAmounts = _formKey.currentState!.validate();
    final targetDate = _targetDate;
    // Sem data válida o rascunho usa a inicial só para checar os outros
    // campos; a data ausente tem mensagem própria.
    final draft = _draft(targetDate ?? _initial.targetDate);
    setState(() {
      _problems = draft.problems();
      _isDateMissing = targetDate == null;
      _saveError = null;
    });
    if (!hasValidAmounts || _problems.isNotEmpty || targetDate == null) return;

    setState(() => _isSaving = true);
    final repository = ref.read(projectRepositoryProvider);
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
        _saveError = 'Não foi possível salvar o projeto. Tente de novo.';
      });
    }
  }

  /// Exclui na hora e oferece "Desfazer", em vez de pedir confirmação.
  Future<void> _delete(Project project) async {
    final repository = ref.read(projectRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await repository.delete(project.id);
    } on Object {
      if (mounted) setState(() => _saveError = 'Não foi possível excluir.');
      return;
    }
    navigator.pop();
    showUndoSnackBarOn(
      messenger,
      message: '${project.name} excluído.',
      onUndo: () => repository.restore(project.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    final types = _selectableTypes(ref.watch(projectTypeCategoriesProvider));
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 18,
        children: [
          TextFormField(
            controller: _name,
            autofocus: true,
            enabled: !_isSaving,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Nome do projeto',
              hintText: 'Ex.: Troca do carro',
              errorText: _problems[ProjectField.name],
            ),
            onFieldSubmitted: (_) => _submit(),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Expanded(
                child: DropdownButtonFormField<String?>(
                  // Recria o campo quando os tipos terminam de carregar: o
                  // valor inicial só é lido na criação.
                  key: ValueKey(types.length),
                  isExpanded: true,
                  initialValue: types.any((type) => type.id == _categoryId)
                      ? _categoryId
                      : null,
                  decoration: const InputDecoration(labelText: 'Tipo'),
                  items: [
                    const DropdownMenuItem(child: Text('Sem tipo')),
                    for (final type in types)
                      DropdownMenuItem(value: type.id, child: Text(type.name)),
                  ],
                  onChanged: _isSaving
                      ? null
                      : (id) => setState(() => _categoryId = id),
                ),
              ),
              Expanded(
                child: DropdownButtonFormField<ProjectPriority>(
                  isExpanded: true,
                  initialValue: _priority,
                  decoration: const InputDecoration(labelText: 'Prioridade'),
                  items: [
                    for (final priority in ProjectPriority.values)
                      DropdownMenuItem(
                        value: priority,
                        child: Text(priority.label),
                      ),
                  ],
                  onChanged: _isSaving
                      ? null
                      : (priority) =>
                            setState(() => _priority = priority ?? _priority),
                ),
              ),
            ],
          ),
          DateField(
            label: 'Data prevista',
            initialValue: _initial.targetDate,
            enabled: !_isSaving,
            errorText: _isDateMissing ? _missingDateMessage : null,
            onChanged: (date) => _targetDate = date,
            onSubmitted: _submit,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Expanded(
                child: MoneyField(
                  label: 'Valor necessário',
                  initialValue: _initial.target,
                  enabled: !_isSaving,
                  errorText: _problems[ProjectField.target],
                  onChanged: (value) => _target = value,
                  onSubmitted: _submit,
                ),
              ),
              Expanded(
                child: MoneyField(
                  label: 'Já alocado',
                  initialValue: _initial.allocated,
                  enabled: !_isSaving,
                  errorText: _problems[ProjectField.allocated],
                  onChanged: (value) => _allocated = value,
                  onSubmitted: _submit,
                ),
              ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Projeto ativo'),
            subtitle: const Text('Projetos inativos não entram nos totais.'),
            value: _isActive,
            onChanged: _isSaving
                ? null
                : (isActive) => setState(() => _isActive = isActive),
          ),
          FormActions(
            saveLabel: 'Salvar projeto',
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

  /// Categorias arquivadas só aparecem se for o tipo que o projeto já tem.
  List<Category> _selectableTypes(List<Category> types) => [
    for (final type in types)
      if (!type.isArchived || type.id == widget.existing?.categoryId) type,
  ];
}
