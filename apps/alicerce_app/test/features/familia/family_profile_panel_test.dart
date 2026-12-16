import 'package:alicerce_app/app/session/repositories.dart';
import 'package:alicerce_app/app/theme/app_theme.dart';
import 'package:alicerce_app/features/familia/family_profile_panel.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import '../contas/fake_repositories.dart' show FakePersonRepository;
import '../plano/fake_household_repository.dart';

/// Só a renda por titular importa para o Perfil; o resto volta vazio.
final class _FakeReportRepository implements ReportRepository {
  _FakeReportRepository(this.incomes);

  final List<PersonMonthIncome> incomes;

  @override
  Stream<List<PersonMonthIncome>> watchIncomeByPerson({
    required Month from,
    required Month to,
  }) => Stream.value(incomes);

  @override
  Stream<List<int>> watchYearsWithTransactions() => Stream.value(const []);

  @override
  Stream<List<CategoryMonthTotal>> watchCategoryTotals({
    required Month from,
    required Month to,
  }) => Stream.value(const []);

  @override
  Stream<List<TagTotal>> watchTagTotals({
    required Month from,
    required Month to,
  }) => Stream.value(const []);
}

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  final today = DateTime(2026, 12, 13);
  final ana = Person(
    id: 'p-ana',
    name: 'Ana',
    kind: PersonKind.holder,
    birthDate: DateTime(1988, 12, 14),
  );
  const davi = Person(id: 'p-davi', name: 'Davi', kind: PersonKind.holder);
  const elisa = Person(
    id: 'p-elisa',
    name: 'Elisa',
    kind: PersonKind.dependent,
  );

  late FakePersonRepository people;
  late FakeHouseholdRepository household;

  Future<void> openProfile(
    WidgetTester tester, {
    List<PersonMonthIncome> incomes = const [],
  }) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    people = FakePersonRepository([ana, davi, elisa]);
    household = FakeHouseholdRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          personRepositoryProvider.overrideWithValue(people),
          householdRepositoryProvider.overrideWithValue(household),
          reportRepositoryProvider.overrideWithValue(
            _FakeReportRepository(incomes),
          ),
          clockProvider.overrideWithValue(() => today),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showFamilyProfile(context),
                child: const Text('Abrir perfil'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir perfil'));
    await tester.pumpAndSettle();
  }

  PersonMonthIncome income(Month month, Person person, int cents) =>
      PersonMonthIncome(
        month: month,
        personId: person.id,
        income: Money.fromCents(cents),
      );

  testWidgets('lista titulares com idade e dependentes, e o nome da família', (
    tester,
  ) async {
    await openProfile(tester);

    expect(find.text('Perfil da família'), findsOneWidget);
    expect(find.text('Ana, Davi e Elisa'), findsOneWidget);
    expect(find.text('Titulares'), findsOneWidget);
    expect(find.text('Dependentes'), findsOneWidget);
    // Ana faz 38 anos amanhã: ainda tem 37.
    expect(find.text('37 anos'), findsOneWidget);
    expect(find.text('Sem data de nascimento'), findsNWidgets(2));
  });

  testWidgets('mostra a renda média de cada titular nos 3 últimos meses '
      'fechados', (tester) async {
    await openProfile(
      tester,
      incomes: [
        income(Month(2026, 10), ana, 1000000),
        income(Month(2026, 11), ana, 1000000),
        income(Month(2026, 11), davi, 300000),
      ],
    );

    expect(find.textContaining('renda média R\$ 10.000,00'), findsOneWidget);
    expect(find.textContaining('renda média R\$ 1.500,00'), findsOneWidget);
  });

  testWidgets('sem renda lançada, a linha do titular fica só com a idade', (
    tester,
  ) async {
    await openProfile(tester);

    expect(find.textContaining('renda média'), findsNothing);
  });

  testWidgets('o botão "Salvar nome" só liga quando o nome muda', (
    tester,
  ) async {
    await openProfile(tester);
    final saveButton = find.widgetWithText(FilledButton, 'Salvar nome');
    expect(tester.widget<FilledButton>(saveButton).onPressed, isNull);

    await tester.enterText(
      find.byType(TextFormField).first,
      '  Família Borges ',
    );
    await tester.pump();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(household.savedNames, ['  Família Borges ']);
    expect(find.text('Família Borges'), findsOneWidget);
    expect(tester.widget<FilledButton>(saveButton).onPressed, isNull);
  });

  testWidgets('nome da família em branco mostra o problema no campo', (
    tester,
  ) async {
    await openProfile(tester);

    await tester.enterText(find.byType(TextFormField).first, '   ');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Salvar nome'));
    await tester.pumpAndSettle();

    expect(find.text('Dê um nome para a família.'), findsOneWidget);
    expect(household.savedNames, isEmpty);
  });

  testWidgets('adiciona um dependente', (tester) async {
    await openProfile(tester);

    await tester.tap(find.text('Adicionar dependente'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Nome'), 'Beto');
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(people.people.last.name, 'Beto');
    expect(people.people.last.kind, PersonKind.dependent);
    expect(find.text('Beto'), findsOneWidget);
  });

  testWidgets('recusa um nome que já existe', (tester) async {
    await openProfile(tester);

    await tester.tap(find.text('Adicionar titular'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Nome'), 'ana');
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(
      find.text('Já existe alguém com esse nome; use um apelido.'),
      findsOneWidget,
    );
    expect(people.people, hasLength(3));
  });

  testWidgets('edita o nome de uma pessoa', (tester) async {
    await openProfile(tester);

    await tester.tap(find.byTooltip('Editar Elisa'));
    await tester.pumpAndSettle();
    expect(find.text('Editar dependente'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nome'),
      'Elisa Maria',
    );
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(people.people.last.name, 'Elisa Maria');
    expect(find.text('Elisa Maria'), findsOneWidget);
  });

  testWidgets('remove uma pessoa e oferece desfazer', (tester) async {
    await openProfile(tester);

    await tester.tap(find.byTooltip('Editar Elisa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remover'));
    await tester.pumpAndSettle();

    expect(people.deletedIds, ['p-elisa']);
    expect(find.text('Elisa saiu da família.'), findsOneWidget);

    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();

    expect(people.deletedIds, isEmpty);
    expect(find.text('Elisa'), findsOneWidget);
  });

  testWidgets('diz onde a pessoa ainda é usada em vez de remover', (
    tester,
  ) async {
    await openProfile(tester);
    people.blockedRemovals['p-davi'] = PersonInUse(['contas', 'apólices']);

    await tester.tap(find.byTooltip('Editar Davi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remover'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Esta pessoa ainda aparece em contas, apólices. '
        'Troque o titular por lá antes de remover.',
      ),
      findsOneWidget,
    );
    expect(find.text('Editar titular'), findsOneWidget);
    expect(people.deletedIds, isEmpty);
  });
}
