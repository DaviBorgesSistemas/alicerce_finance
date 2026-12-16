import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/session/repositories.dart';
import '../../../app/theme/app_colors.dart';
import '../../../ui/date_field.dart';
import '../../../ui/form_actions.dart';
import '../../../ui/side_panel.dart';
import '../../agenda/agenda_providers.dart';
import '../people_provider.dart';

/// Abre o painel de cadastro de uma pessoa nova do tipo [kind], ou de edição
/// de [existing] (o tipo dela não muda). Devolve a pessoa removida, se foi
/// removida; quem abriu mostra o "Desfazer" (o painel do Perfil continua
/// aberto atrás deste e cobriria um aviso na tela).
Future<Person?> showPersonForm(
  BuildContext context, {
  required PersonKind kind,
  Person? existing,
}) => showSidePanel<Person>(
  context,
  title: switch ((existing, kind)) {
    (null, PersonKind.holder) => 'Novo titular',
    (null, PersonKind.dependent) => 'Novo dependente',
    (_, PersonKind.holder) => 'Editar titular',
    (_, PersonKind.dependent) => 'Editar dependente',
  },
  width: 420,
  body: _PersonForm(kind: kind, existing: existing),
);

class _PersonForm extends ConsumerStatefulWidget {
  const _PersonForm({required this.kind, required this.existing});

  final PersonKind kind;
  final Person? existing;

  @override
  ConsumerState<_PersonForm> createState() => _PersonFormState();
}

class _PersonFormState extends ConsumerState<_PersonForm> {
  late final _name = TextEditingController(text: widget.existing?.name);
  late DateTime? _birthDate = widget.existing?.birthDate;
  Map<PersonField, String> _problems = const {};
  String? _saveError;
  bool _isSaving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  PersonDraft _draft() =>
      PersonDraft(name: _name.text, kind: widget.kind, birthDate: _birthDate);

  Future<void> _submit() async {
    final draft = _draft();
    final existing = widget.existing;
    final people = ref.read(peopleProvider).value ?? const <Person>[];
    setState(() {
      _problems = draft.problems(
        others: people.where((person) => person.id != existing?.id),
        today: ref.read(todayProvider),
      );
      _saveError = null;
    });
    if (_problems.isNotEmpty) return;

    setState(() => _isSaving = true);
    final repository = ref.read(personRepositoryProvider);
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
        _saveError = 'Não foi possível salvar. Tente de novo.';
      });
    }
  }

  /// Remove na hora e fecha devolvendo a pessoa, para quem abriu oferecer
  /// "Desfazer". Se a pessoa ainda estiver em uso, o painel fica aberto
  /// dizendo onde.
  Future<void> _delete(Person person) async {
    final navigator = Navigator.of(context);
    try {
      await ref.read(personRepositoryProvider).delete(person.id);
    } on PersonRemovalBlocked catch (blocked) {
      if (mounted) setState(() => _saveError = blocked.message);
      return;
    } on Object {
      if (mounted) setState(() => _saveError = 'Não foi possível remover.');
      return;
    }
    navigator.pop(person);
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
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
            labelText: 'Nome',
            errorText: _problems[PersonField.name],
          ),
        ),
        DateField(
          label: 'Data de nascimento (opcional)',
          initialValue: _birthDate,
          enabled: !_isSaving,
          errorText: _problems[PersonField.birthDate],
          onChanged: (date) => _birthDate = date,
          onSubmitted: _submit,
        ),
        FormActions(
          saveLabel: 'Salvar',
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
                label: const Text('Remover'),
              ),
          ],
        ),
      ],
    );
  }
}
