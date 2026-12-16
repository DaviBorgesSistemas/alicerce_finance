import 'package:alicerce_app/app/session/repositories.dart';
import 'package:alicerce_app/app/theme/app_theme.dart';
import 'package:alicerce_app/features/futuro/futuro_page.dart';
import 'package:alicerce_app/features/futuro/retirement_providers.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import '../contas/fake_repositories.dart';
import '../lancamentos/fake_lancamentos_repositories.dart';
import 'fake_project_repository.dart';
import 'fake_retirement_repository.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  const projectsGroup = CategoryGroup(
    id: 'g-projetos',
    code: 'projetos',
    name: 'Projetos',
    kind: CategoryGroupKind.expense,
    colorHex: '#3772bd',
  );
  const otherGroup = CategoryGroup(
    id: 'g-obrig',
    code: 'obrig',
    name: 'Despesas obrigatórias',
    kind: CategoryGroupKind.expense,
    colorHex: '#1f6150',
  );
  const vehicles = Category(
    id: 'c-veiculos',
    name: 'Veículos',
    group: projectsGroup,
  );
  const trips = Category(
    id: 'c-viagens',
    name: 'Viagens',
    group: projectsGroup,
  );
  const groceries = Category(
    id: 'c-mercado',
    name: 'Mercado',
    group: otherGroup,
  );

  // Hoje: 15/12/2026. Faltam 6 meses para o carro, 24 para a viagem.
  final carChange = Project(
    id: 'carro',
    name: 'Troca do carro',
    categoryId: vehicles.id,
    targetDate: DateTime(2027, 6, 10),
    priority: ProjectPriority.essential,
    target: const Money.fromCents(6000000),
    allocated: const Money.fromCents(1800000),
    isActive: true,
  );
  final kitchen = Project(
    id: 'cozinha',
    name: 'Reforma da cozinha',
    targetDate: DateTime(2026, 10, 1),
    priority: ProjectPriority.essential,
    target: const Money.fromCents(1000000),
    allocated: const Money.fromCents(1000000),
    isActive: true,
  );
  final europeTrip = Project(
    id: 'viagem',
    name: 'Viagem à Europa',
    categoryId: trips.id,
    targetDate: DateTime(2028, 12, 1),
    priority: ProjectPriority.wish,
    target: const Money.fromCents(2400000),
    allocated: Money.zero,
    isActive: true,
  );
  final beachHouse = Project(
    id: 'praia',
    name: 'Casa na praia',
    targetDate: DateTime(2032, 1, 1),
    priority: ProjectPriority.dream,
    target: const Money.fromCents(50000000),
    allocated: const Money.fromCents(5000000),
    isActive: true,
  );
  final allProjects = [carChange, kitchen, europeTrip, beachHouse];

  Future<void> pumpPage(
    WidgetTester tester, {
    FakeProjectRepository? projects,
    Size size = const Size(1440, 2400),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          projectRepositoryProvider.overrideWithValue(
            projects ?? FakeProjectRepository(),
          ),
          categoryRepositoryProvider.overrideWithValue(
            FakeCategoryRepository([vehicles, trips, groceries]),
          ),
          // Sem data de nascimento o simulador só mostra o convite; os
          // testes dele ficam em retirement_simulator_test.dart.
          retirementRepositoryProvider.overrideWithValue(
            FakeRetirementRepository(),
          ),
          personRepositoryProvider.overrideWithValue(
            FakePersonRepository(const [
              Person(id: 'p-ana', name: 'Ana', kind: PersonKind.holder),
            ]),
          ),
          retirementInvestedTodayProvider.overrideWithValue(
            const AsyncData(Money.zero),
          ),
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 15)),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(body: FuturoPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openNewProjectForm(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(OutlinedButton, 'Novo projeto'));
    await tester.pumpAndSettle();
  }

  Future<void> fillField(WidgetTester tester, String label, String text) =>
      tester.enterText(find.widgetWithText(TextFormField, label), text);

  testWidgets('sem projetos, explica e oferece o cadastro', (tester) async {
    await pumpPage(tester);

    expect(find.text('Nenhum projeto cadastrado ainda.'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Novo projeto'), findsOneWidget);
  });

  testWidgets('erro ao carregar oferece tentar de novo', (tester) async {
    final projects = FakeProjectRepository()..shouldFail = true;
    await pumpPage(tester, projects: projects);

    expect(
      find.textContaining('Não foi possível carregar os projetos'),
      findsOneWidget,
    );

    projects.shouldFail = false;
    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();

    expect(find.text('Nenhum projeto cadastrado ainda.'), findsOneWidget);
  });

  group('visão Prioridade', () {
    testWidgets('mostra três colunas com o total e o número de ativos', (
      tester,
    ) async {
      await pumpPage(tester, projects: FakeProjectRepository(allProjects));

      expect(find.text('ESSENCIAL'), findsOneWidget);
      expect(find.text('DESEJO'), findsOneWidget);
      expect(find.text('SONHO'), findsOneWidget);
      // Essencial: R$ 60.000 do carro + R$ 10.000 da cozinha.
      expect(find.bySemanticsLabel(r'R$ 70.000,00'), findsOneWidget);
      expect(find.text('· 2 ativos'), findsOneWidget);
      expect(find.text('· 1 ativo'), findsNWidgets(2));
    });

    testWidgets('o cartão mostra data, prazo e quanto já foi alocado', (
      tester,
    ) async {
      await pumpPage(tester, projects: FakeProjectRepository(allProjects));

      expect(find.text('Troca do carro'), findsOneWidget);
      expect(find.text('10/06/2027 · em 6 meses'), findsOneWidget);
      expect(find.text('Alocado: R\$ 18.000,00 (30%)'), findsOneWidget);
      expect(find.text('Meta: R\$ 60.000,00'), findsOneWidget);
    });

    testWidgets('data que passou diz "concluído" com palavras', (tester) async {
      await pumpPage(tester, projects: FakeProjectRepository([kitchen]));

      expect(find.text('01/10/2026 · concluído'), findsOneWidget);
    });

    testWidgets('data neste mês diz "este mês"', (tester) async {
      final thisMonth = Project(
        id: 'mes',
        name: 'Matrícula',
        targetDate: DateTime(2026, 12, 28),
        priority: ProjectPriority.wish,
        target: const Money.fromCents(80000),
        allocated: Money.zero,
        isActive: true,
      );
      await pumpPage(tester, projects: FakeProjectRepository([thisMonth]));

      expect(find.text('28/12/2026 · este mês'), findsOneWidget);
    });

    testWidgets('coluna sem projetos diz "Sem projetos"', (tester) async {
      await pumpPage(tester, projects: FakeProjectRepository([carChange]));

      expect(find.text('Sem projetos'), findsNWidgets(2));
    });

    testWidgets('em janela estreita o quadro rola sem estourar', (
      tester,
    ) async {
      await pumpPage(
        tester,
        projects: FakeProjectRepository(allProjects),
        size: const Size(700, 1600),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Troca do carro'), findsOneWidget);
    });
  });

  group('visão Tabela', () {
    Future<void> showTable(WidgetTester tester) async {
      await tester.tap(find.text('Tabela'));
      await tester.pumpAndSettle();
    }

    testWidgets('lista projeto, prioridade, data, meta, alocado e falta/mês', (
      tester,
    ) async {
      await pumpPage(tester, projects: FakeProjectRepository(allProjects));
      await showTable(tester);

      expect(find.text('Falta / mês'), findsOneWidget);
      expect(find.text('Essencial'), findsNWidgets(2));
      expect(find.text('10/06/2027'), findsOneWidget);
      // Faltam R$ 42.000 em 6 meses.
      expect(find.bySemanticsLabel(r'R$ 7.000,00'), findsOneWidget);
      // Projeto completo ou com data passada não tem quanto guardar.
      expect(find.text('—'), findsOneWidget);
    });

    testWidgets('as linhas seguem a ordem das datas', (tester) async {
      await pumpPage(tester, projects: FakeProjectRepository(allProjects));
      await showTable(tester);

      final cozinhaTop = tester.getTopLeft(find.text('Reforma da cozinha')).dy;
      final carroTop = tester.getTopLeft(find.text('Troca do carro')).dy;
      final praiaTop = tester.getTopLeft(find.text('Casa na praia')).dy;
      expect(cozinhaTop, lessThan(carroTop));
      expect(carroTop, lessThan(praiaTop));
    });

    testWidgets('projeto inativo é marcado com a palavra "inativo"', (
      tester,
    ) async {
      final paused = Project(
        id: 'pausado',
        name: 'Curso de inglês',
        targetDate: DateTime(2027, 3, 1),
        priority: ProjectPriority.wish,
        target: const Money.fromCents(300000),
        allocated: Money.zero,
        isActive: false,
      );
      await pumpPage(tester, projects: FakeProjectRepository([paused]));
      await showTable(tester);

      expect(find.text('Curso de inglês (inativo)'), findsOneWidget);
    });
  });

  group('visão Resumo', () {
    testWidgets('soma os projetos ativos de cada prazo', (tester) async {
      await pumpPage(tester, projects: FakeProjectRepository(allProjects));
      await tester.tap(find.text('Resumo'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Curto prazo'), findsOneWidget);
      expect(find.textContaining('Médio prazo'), findsOneWidget);
      expect(find.textContaining('Longo prazo'), findsOneWidget);
      // Curto: carro e viagem (a cozinha já passou e não conta).
      expect(find.text('2 projetos ativos'), findsOneWidget);
      expect(find.text('0 projetos ativos'), findsOneWidget);
      expect(find.text('1 projeto ativo'), findsOneWidget);
      expect(find.bySemanticsLabel(r'R$ 84.000,00'), findsOneWidget);
      expect(find.bySemanticsLabel(r'R$ 18.000,00'), findsOneWidget);
      // R$ 42.000 em 6 meses (carro) + R$ 24.000 em 24 meses (viagem).
      expect(find.bySemanticsLabel(r'R$ 8.000,00'), findsOneWidget);
      expect(find.text('21% da meta guardado'), findsOneWidget);
    });
  });

  testWidgets('desligar a chave tira o projeto dos totais e marca "Inativo"', (
    tester,
  ) async {
    final projects = FakeProjectRepository([carChange, europeTrip]);
    await pumpPage(tester, projects: projects);
    expect(find.bySemanticsLabel(r'R$ 60.000,00'), findsOneWidget);

    await tester.tap(find.byTooltip('Desativar Troca do carro'));
    await tester.pumpAndSettle();

    expect(projects.projects.first.isActive, isFalse);
    expect(find.text('· 0 ativos'), findsNWidgets(2));
    expect(find.text('Inativo · 10/06/2027 · em 6 meses'), findsOneWidget);

    await tester.tap(find.byTooltip('Ativar Troca do carro'));
    await tester.pumpAndSettle();

    expect(projects.projects.first.isActive, isTrue);
    expect(find.text('· 1 ativo'), findsNWidgets(2));
  });

  testWidgets(
    'a chave da coluna liga e desliga todos os projetos da prioridade',
    (tester) async {
      final projects = FakeProjectRepository([carChange, europeTrip]);
      await pumpPage(tester, projects: projects);

      await tester.tap(
        find.byTooltip('Desativar todos os projetos de prioridade desejo'),
      );
      await tester.pumpAndSettle();

      List<Project> wishProjects() => projects.projects
          .where((project) => project.priority == ProjectPriority.wish)
          .toList();

      expect(wishProjects(), isNotEmpty);
      expect(wishProjects().every((project) => !project.isActive), isTrue);

      await tester.tap(
        find.byTooltip('Ativar todos os projetos de prioridade desejo'),
      );
      await tester.pumpAndSettle();

      expect(wishProjects().every((project) => project.isActive), isTrue);
    },
  );

  testWidgets('a visão escolhida continua ao sair e voltar para a tela', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      overrides: [
        projectRepositoryProvider.overrideWithValue(
          FakeProjectRepository(allProjects),
        ),
        categoryRepositoryProvider.overrideWithValue(
          FakeCategoryRepository([vehicles, trips]),
        ),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 15)),
      ],
    );
    addTearDown(container.dispose);
    Future<void> pumpScreen(Widget screen) async {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: buildAppTheme(),
            home: Scaffold(body: screen),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await pumpScreen(const FuturoPage());
    await tester.tap(find.text('Resumo'));
    await tester.pumpAndSettle();
    await pumpScreen(const SizedBox());
    await pumpScreen(const FuturoPage());

    expect(find.textContaining('Curto prazo'), findsOneWidget);
  });

  group('cadastro', () {
    testWidgets('cria um projeto pelo painel', (tester) async {
      final projects = FakeProjectRepository();
      await pumpPage(tester, projects: projects);

      await openNewProjectForm(tester);
      expect(find.text('Novo projeto'), findsWidgets);
      await fillField(tester, 'Nome do projeto', '  Viagem de férias ');
      await fillField(tester, 'Valor necessário', '12000,00');
      await fillField(tester, 'Já alocado', '2500,50');
      await tester.tap(find.text('Salvar projeto'));
      await tester.pumpAndSettle();

      final saved = projects.projects.single;
      expect(saved.name, 'Viagem de férias');
      expect(saved.target, const Money.fromCents(1200000));
      expect(saved.allocated, const Money.fromCents(250050));
      expect(saved.priority, ProjectPriority.essential);
      expect(saved.categoryId, isNull);
      expect(saved.isActive, isTrue);
      // Sem mexer na data, vale um ano depois de hoje.
      expect(saved.targetDate, DateTime(2027, 12, 1));
      expect(find.text('Salvar projeto'), findsNothing);
      expect(find.text('Viagem de férias'), findsOneWidget);
    });

    testWidgets(
      'escolhe o tipo entre as categorias da classificação Projetos',
      (tester) async {
        final projects = FakeProjectRepository();
        await pumpPage(tester, projects: projects);

        await openNewProjectForm(tester);
        await fillField(tester, 'Nome do projeto', 'Carro novo');
        await tester.tap(find.text('Sem tipo'));
        await tester.pumpAndSettle();
        // Só os tipos da classificação Projetos aparecem.
        expect(find.text('Mercado'), findsNothing);
        await tester.tap(find.text('Veículos').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Salvar projeto'));
        await tester.pumpAndSettle();

        expect(projects.projects.single.categoryId, vehicles.id);
      },
    );

    testWidgets('projeto sem nome não salva e mostra o problema no campo', (
      tester,
    ) async {
      final projects = FakeProjectRepository();
      await pumpPage(tester, projects: projects);

      await openNewProjectForm(tester);
      await tester.tap(find.text('Salvar projeto'));
      await tester.pumpAndSettle();

      expect(find.text('Dê um nome ao projeto.'), findsOneWidget);
      expect(projects.projects, isEmpty);
    });

    testWidgets('data incompleta não salva e pede o formato', (tester) async {
      final projects = FakeProjectRepository();
      await pumpPage(tester, projects: projects);

      await openNewProjectForm(tester);
      await fillField(tester, 'Nome do projeto', 'Reserva');
      await fillField(tester, 'Data prevista', '12/2027');
      await tester.tap(find.text('Salvar projeto'));
      await tester.pumpAndSettle();

      expect(
        find.text('Informe a data prevista no formato 13/12/2026.'),
        findsOneWidget,
      );
      expect(projects.projects, isEmpty);
    });

    testWidgets('Enter no campo de valor salva o projeto', (tester) async {
      final projects = FakeProjectRepository();
      await pumpPage(tester, projects: projects);

      await openNewProjectForm(tester);
      await fillField(tester, 'Nome do projeto', 'Reserva');
      await tester.tap(find.widgetWithText(TextFormField, 'Já alocado'));
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(projects.projects.single.name, 'Reserva');
    });

    testWidgets('Esc fecha o painel sem salvar', (tester) async {
      final projects = FakeProjectRepository();
      await pumpPage(tester, projects: projects);

      await openNewProjectForm(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(find.text('Salvar projeto'), findsNothing);
      expect(projects.projects, isEmpty);
    });
  });

  group('edição', () {
    testWidgets('abre o projeto pelo nome e salva as mudanças', (tester) async {
      final projects = FakeProjectRepository([carChange]);
      await pumpPage(tester, projects: projects);

      await tester.tap(find.text('Troca do carro'));
      await tester.pumpAndSettle();
      expect(find.text('Editar projeto'), findsOneWidget);
      await fillField(tester, 'Nome do projeto', 'Carro elétrico');
      await fillField(tester, 'Já alocado', '20000,00');
      await tester.tap(find.text('Salvar projeto'));
      await tester.pumpAndSettle();

      final saved = projects.projects.single;
      expect(saved.name, 'Carro elétrico');
      expect(saved.allocated, const Money.fromCents(2000000));
      expect(saved.target, carChange.target);
      expect(saved.categoryId, vehicles.id);
      expect(find.text('Alocado: R\$ 20.000,00 (33%)'), findsOneWidget);
    });

    testWidgets('desligar "Projeto ativo" no painel desativa o projeto', (
      tester,
    ) async {
      final projects = FakeProjectRepository([carChange]);
      await pumpPage(tester, projects: projects);

      await tester.tap(find.text('Troca do carro'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Projeto ativo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar projeto'));
      await tester.pumpAndSettle();

      expect(projects.projects.single.isActive, isFalse);
    });
  });

  group('exclusão', () {
    testWidgets('exclui sem confirmar e o Desfazer traz o projeto de volta', (
      tester,
    ) async {
      final projects = FakeProjectRepository([carChange]);
      await pumpPage(tester, projects: projects);

      await tester.tap(find.text('Troca do carro'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();

      expect(projects.projects, isEmpty);
      expect(find.text('Troca do carro excluído.'), findsOneWidget);
      expect(find.text('Nenhum projeto cadastrado ainda.'), findsOneWidget);

      await tester.tap(find.text('Desfazer'));
      await tester.pumpAndSettle();

      expect(projects.projects.single.name, 'Troca do carro');
      expect(find.text('Troca do carro'), findsOneWidget);
    });
  });
}
