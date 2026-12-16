import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/session/repositories.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import '../../ui/notice_banner.dart';
import '../../ui/side_panel.dart';
import '../agenda/agenda_providers.dart';
import 'family_providers.dart';
import 'people_provider.dart';
import 'widgets/person_form.dart';
import 'widgets/person_tile.dart';

/// Abre o Perfil da família: o nome usado na saudação, os titulares (com a
/// renda média de cada um) e os dependentes.
Future<void> showFamilyProfile(BuildContext context) => showSidePanel<void>(
  context,
  title: 'Perfil da família',
  width: 480,
  body: const _FamilyProfile(),
);

class _FamilyProfile extends ConsumerStatefulWidget {
  const _FamilyProfile();

  @override
  ConsumerState<_FamilyProfile> createState() => _FamilyProfileState();
}

class _FamilyProfileState extends ConsumerState<_FamilyProfile> {
  late final _name = TextEditingController(
    text: ref.read(householdNameProvider).value,
  );

  /// A família mexeu no campo: o nome que chegar do banco não o sobrescreve.
  bool _isNameEdited = false;
  String? _nameProblem;
  String? _nameError;
  bool _isSavingName = false;

  /// A última pessoa removida, enquanto o "Desfazer" está à mostra.
  Person? _removedPerson;

  @override
  void initState() {
    super.initState();
    // O nome pode chegar do banco depois de o painel abrir.
    ref.listenManual(householdNameProvider, (_, next) {
      final savedName = next.value;
      if (savedName != null && !_isNameEdited) _name.text = savedName;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _openPersonForm(PersonKind kind, Person? existing) async {
    final removed = await showPersonForm(
      context,
      kind: kind,
      existing: existing,
    );
    if (mounted) setState(() => _removedPerson = removed);
  }

  Future<void> _undoRemoval(Person person) async {
    setState(() => _removedPerson = null);
    await ref.read(personRepositoryProvider).restore(person.id);
  }

  Future<void> _saveName() async {
    final problem = FamilyDraft.householdNameProblem(_name.text);
    setState(() {
      _nameProblem = problem;
      _nameError = null;
    });
    if (problem != null) return;

    setState(() => _isSavingName = true);
    try {
      await ref.read(householdRepositoryProvider).saveName(_name.text);
      if (!mounted) return;
      _name.text = _name.text.trim();
      setState(() => _isSavingName = false);
    } on Object {
      if (!mounted) return;
      setState(() {
        _isSavingName = false;
        _nameError = 'Não foi possível salvar o nome. Tente de novo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final savedName = ref.watch(householdNameProvider).value ?? '';
    final people = ref.watch(peopleProvider).value ?? const <Person>[];
    final today = ref.watch(todayProvider);
    final incomes = ref.watch(
      personIncomeReportProvider(ReportRange.threeMonths),
    );
    final holders = [
      for (final person in people)
        if (person.isHolder) person,
    ];
    final dependents = [
      for (final person in people)
        if (!person.isHolder) person,
    ];

    final removedPerson = _removedPerson;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 24,
      children: [
        if (removedPerson != null)
          NoticeBanner(
            icon: LucideIcons.userMinus,
            message: '${removedPerson.name} saiu da família.',
            action: TextButton(
              onPressed: () => _undoRemoval(removedPerson),
              child: const Text('Desfazer'),
            ),
          ),
        _NameSection(
          controller: _name,
          problem: _nameProblem,
          error: _nameError,
          isSaving: _isSavingName,
          canSave: _name.text.trim() != savedName,
          onSave: _saveName,
          onChanged: () => setState(() => _isNameEdited = true),
        ),
        _PeopleSection(
          title: 'Titulares',
          description:
              'Adultos que cuidam das finanças. Aparecem em contas, cartões, '
              'bens, apólices e na renda de cada um.',
          addLabel: 'Adicionar titular',
          kind: PersonKind.holder,
          people: holders,
          today: today,
          onOpenForm: _openPersonForm,
          averageIncomeOf: (person) => _averageIncome(incomes.value, person),
        ),
        _PeopleSection(
          title: 'Dependentes',
          description: 'Aparecem em categorias, projetos e seguros.',
          addLabel: 'Adicionar dependente',
          kind: PersonKind.dependent,
          people: dependents,
          today: today,
          onOpenForm: _openPersonForm,
        ),
      ],
    );
  }

  /// A renda média do titular, ou `null` sem renda nos últimos meses
  /// fechados (a linha fica sem o trecho de renda).
  static Money? _averageIncome(PersonIncomeReport? report, Person person) {
    if (report == null) return null;
    for (final row in report.holders) {
      if (row.person?.id == person.id && row.average.isPositive) {
        return row.average;
      }
    }
    return null;
  }
}

class _NameSection extends StatelessWidget {
  const _NameSection({
    required this.controller,
    required this.problem,
    required this.error,
    required this.isSaving,
    required this.canSave,
    required this.onSave,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String? problem;
  final String? error;
  final bool isSaving;
  final bool canSave;
  final VoidCallback onSave;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        TextFormField(
          controller: controller,
          enabled: !isSaving,
          onChanged: (_) => onChanged(),
          onFieldSubmitted: (_) => canSave ? onSave() : null,
          decoration: InputDecoration(
            labelText: 'Nome da família',
            helperText: 'Aparece na saudação do Início e no menu.',
            errorText: problem ?? error,
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton(
            onPressed: isSaving || !canSave ? null : onSave,
            child: Text(isSaving ? 'Salvando…' : 'Salvar nome'),
          ),
        ),
      ],
    );
  }
}

class _PeopleSection extends StatelessWidget {
  const _PeopleSection({
    required this.title,
    required this.description,
    required this.addLabel,
    required this.kind,
    required this.people,
    required this.today,
    required this.onOpenForm,
    this.averageIncomeOf,
  });

  final String title;
  final String description;
  final String addLabel;
  final PersonKind kind;
  final List<Person> people;
  final DateTime today;

  /// Abre o formulário de uma pessoa nova ([existing] nulo) ou de uma
  /// existente.
  final void Function(PersonKind kind, Person? existing) onOpenForm;

  /// Só os titulares mostram a renda média.
  final Money? Function(Person person)? averageIncomeOf;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: AppTypography.body(
              weight: FontWeight.w800,
            ).copyWith(color: colors.ink),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          description,
          style: AppTypography.small().copyWith(color: colors.muted),
        ),
        const SizedBox(height: 6),
        if (people.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(
              'Ninguém cadastrado.',
              style: AppTypography.small().copyWith(color: colors.muted),
            ),
          ),
        for (final person in people)
          PersonTile(
            person: person,
            today: today,
            averageIncome: averageIncomeOf?.call(person),
            onEdit: () => onOpenForm(kind, person),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => onOpenForm(kind, null),
            icon: const Icon(LucideIcons.userPlus, size: 17),
            label: Text(addLabel),
          ),
        ),
      ],
    );
  }
}
