import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/session/repositories.dart';
import '../../../ui/date_field.dart';
import '../../../ui/form_actions.dart';
import '../../../ui/side_panel.dart';
import '../../agenda/agenda_providers.dart';
import '../retirement_providers.dart';

/// Abre as configurações do simulador (FUT-08): de quem é a idade, a data de
/// nascimento dela e a expectativa de vida.
Future<void> showRetirementSettings(BuildContext context) =>
    showSidePanel<void>(
      context,
      title: 'Configurações do simulador',
      width: 440,
      body: const _RetirementSettingsForm(),
    );

class _RetirementSettingsForm extends ConsumerStatefulWidget {
  const _RetirementSettingsForm();

  @override
  ConsumerState<_RetirementSettingsForm> createState() =>
      _RetirementSettingsFormState();
}

class _RetirementSettingsFormState
    extends ConsumerState<_RetirementSettingsForm> {
  static const _missingBirthDateMessage =
      'Informe a data de nascimento no formato 13/12/1988.';
  static const _missingLifeExpectancyMessage =
      'Informe a expectativa de vida em anos.';

  late final _lifeExpectancy = TextEditingController(
    text: '${_savedPlan.lifeExpectancy}',
  );
  late String? _personId = ref
      .read(retirementReferencePersonProvider)
      .value
      ?.id;
  late DateTime? _birthDate = _person?.birthDate;
  String? _birthDateProblem;
  String? _lifeExpectancyProblem;
  String? _saveError;
  bool _isSaving = false;

  RetirementPlan get _savedPlan =>
      ref.read(retirementPlanProvider).value ?? RetirementPlan.defaults;

  List<Person> get _people => ref.read(peopleProvider).value ?? const [];

  Person? get _person {
    for (final person in _people) {
      if (person.id == _personId) return person;
    }
    return null;
  }

  @override
  void dispose() {
    _lifeExpectancy.dispose();
    super.dispose();
  }

  void _selectPerson(String? personId) => setState(() {
    _personId = personId;
    _birthDate = _person?.birthDate;
    _birthDateProblem = null;
  });

  /// Valida na ordem da tela; devolve o plano a salvar, ou `null` com as
  /// mensagens nos campos.
  RetirementPlan? _validate() {
    final today = ref.read(todayProvider);
    final birthDate = _birthDate;
    final lifeExpectancy = int.tryParse(_lifeExpectancy.text);
    final plan = lifeExpectancy == null
        ? null
        : _savedPlan.copyWith(
            lifeExpectancy: lifeExpectancy,
            referencePersonId: _personId,
          );
    setState(() {
      _saveError = null;
      _birthDateProblem = birthDate == null
          ? _missingBirthDateMessage
          : Person.birthDateProblem(birthDate, today);
      _lifeExpectancyProblem = plan == null
          ? _missingLifeExpectancyMessage
          : plan.problems()[RetirementField.lifeExpectancy];
    });
    if (_birthDateProblem != null || _lifeExpectancyProblem != null) {
      return null;
    }
    return plan;
  }

  Future<void> _submit() async {
    final personId = _personId;
    if (personId == null) {
      setState(() => _saveError = 'Escolha a pessoa de referência.');
      return;
    }
    final birthDate = _birthDate;
    final plan = _validate();
    if (plan == null || birthDate == null) return;

    setState(() => _isSaving = true);
    try {
      await ref
          .read(personRepositoryProvider)
          .setBirthDate(personId, birthDate);
      await ref.read(retirementRepositoryProvider).save(plan);
      if (mounted) Navigator.of(context).pop();
    } on Object {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = 'Não foi possível salvar as configurações. Tente de novo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final people = _people;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: _person?.id,
          decoration: const InputDecoration(
            labelText: 'Pessoa de referência',
            helperText:
                'A idade dela define quanto tempo falta para se '
                'aposentar.',
          ),
          items: [
            for (final person in people)
              DropdownMenuItem(value: person.id, child: Text(person.name)),
          ],
          onChanged: _isSaving ? null : _selectPerson,
        ),
        DateField(
          // Recria o campo ao trocar de pessoa: ele só lê o valor inicial na
          // criação.
          key: ValueKey(_personId),
          label: 'Data de nascimento',
          initialValue: _birthDate,
          enabled: !_isSaving,
          errorText: _birthDateProblem,
          onChanged: (date) => _birthDate = date,
          onSubmitted: _submit,
        ),
        TextFormField(
          controller: _lifeExpectancy,
          enabled: !_isSaving,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            labelText: 'Expectativa de vida (anos)',
            errorText: _lifeExpectancyProblem,
          ),
          onFieldSubmitted: (_) => _submit(),
        ),
        FormActions(
          saveLabel: 'Salvar configurações',
          isSaving: _isSaving,
          errorMessage: _saveError,
          onSave: _submit,
        ),
      ],
    );
  }
}
