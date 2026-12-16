import 'package:alicerce_app/app/session/repositories.dart';
import 'package:alicerce_app/app/theme/app_theme.dart';
import 'package:alicerce_app/features/futuro/futuro_page.dart';
import 'package:alicerce_app/features/futuro/retirement_providers.dart';
import 'package:alicerce_core/alicerce_core.dart';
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

  // Hoje: 15/12/2026. Ana nasceu em 15/12/1988: 38 anos.
  final anaBirthDate = DateTime(1988, 12, 15);
  const withoutBirthDate = Person(
    id: 'p-ana',
    name: 'Ana',
    kind: PersonKind.holder,
  );
  final ana = Person(
    id: 'p-ana',
    name: 'Ana',
    kind: PersonKind.holder,
    birthDate: anaBirthDate,
  );
  const portfolioTotal = Money.fromCents(5000000);

  // Quem quer R$ 8.000,00 por mês aos 65, com R$ 3.000,00 de outras fontes.
  final savedPlan = RetirementPlan.defaults.copyWith(
    desiredIncome: const Money.fromCents(800000),
    otherIncome: const Money.fromCents(300000),
    referencePersonId: 'p-ana',
  );

  late FakeRetirementRepository retirement;
  late FakePersonRepository people;

  Future<void> pumpPage(
    WidgetTester tester, {
    Person person = withoutBirthDate,
    RetirementPlan? plan,
    bool failToLoad = false,
    Size size = const Size(1440, 2400),
  }) async {
    retirement = FakeRetirementRepository(plan ?? savedPlan)
      ..shouldFail = failToLoad;
    people = FakePersonRepository([person]);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          projectRepositoryProvider.overrideWithValue(FakeProjectRepository()),
          categoryRepositoryProvider.overrideWithValue(
            FakeCategoryRepository(const []),
          ),
          retirementRepositoryProvider.overrideWithValue(retirement),
          personRepositoryProvider.overrideWithValue(people),
          retirementInvestedTodayProvider.overrideWithValue(
            const AsyncData(portfolioTotal),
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

  // Ordem na tela: idade, renda desejada, outras fontes, investimento mensal
  // e rentabilidade real.
  const monthlyContributionSlider = 3;
  const desiredIncomeSlider = 1;

  Future<void> moveSlider(WidgetTester tester, int index, double value) async {
    tester.widget<Slider>(find.byType(Slider).at(index)).onChanged!(value);
    await tester.pumpAndSettle();
  }

  Finder button(Type type, String label) => find.widgetWithText(type, label);

  bool isEnabled(WidgetTester tester, Type type, String label) {
    final widget = tester.widget(button(type, label));
    return switch (widget) {
      FilledButton(:final onPressed) => onPressed != null,
      TextButton(:final onPressed) => onPressed != null,
      _ => throw ArgumentError('tipo inesperado: $type'),
    };
  }

  Finder ageTooltips() => find.byWidgetPredicate(
    (widget) => widget is Tooltip && (widget.message ?? '').startsWith('Aos '),
  );

  group('sem data de nascimento', () {
    testWidgets(
      'explica e oferece informar a data, sem gráfico nem controles',
      (tester) async {
        await pumpPage(tester, person: withoutBirthDate);

        expect(
          find.text(
            'Para simular, informe a data de nascimento de quem vai se '
            'aposentar.',
          ),
          findsOneWidget,
        );
        expect(
          button(FilledButton, 'Informar data de nascimento'),
          findsOneWidget,
        );
        expect(find.byType(Slider), findsNothing);
      },
    );

    testWidgets('informar a data pelas configurações libera o simulador', (
      tester,
    ) async {
      await pumpPage(tester, person: withoutBirthDate);

      await tester.tap(button(FilledButton, 'Informar data de nascimento'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Data de nascimento'),
        '15/12/1988',
      );
      await tester.tap(button(FilledButton, 'Salvar configurações'));
      await tester.pumpAndSettle();

      expect(people.people.single.birthDate, anaBirthDate);
      expect(retirement.saveCount, 1);
      expect(find.byType(Slider), findsNWidgets(5));
      expect(find.text('Idade atual: 38 · expectativa: 95'), findsOneWidget);
    });

    testWidgets('data de nascimento no futuro tem mensagem no campo', (
      tester,
    ) async {
      await pumpPage(tester, person: withoutBirthDate);

      await tester.tap(button(FilledButton, 'Informar data de nascimento'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Data de nascimento'),
        '15/12/2030',
      );
      await tester.tap(button(FilledButton, 'Salvar configurações'));
      await tester.pumpAndSettle();

      expect(
        find.text('A data de nascimento não pode estar no futuro.'),
        findsOneWidget,
      );
      expect(people.people.single.birthDate, isNull);
      expect(retirement.saveCount, 0);
    });

    testWidgets('expectativa de vida inválida tem mensagem no campo', (
      tester,
    ) async {
      await pumpPage(tester, person: withoutBirthDate);

      await tester.tap(button(FilledButton, 'Informar data de nascimento'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Data de nascimento'),
        '15/12/1988',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Expectativa de vida (anos)'),
        '60',
      );
      await tester.tap(button(FilledButton, 'Salvar configurações'));
      await tester.pumpAndSettle();

      expect(retirement.saveCount, 0);
      expect(find.textContaining('expectativa de vida'), findsWidgets);
    });
  });

  group('com data de nascimento', () {
    testWidgets('mostra a resposta, o resumo em texto e a legenda', (
      tester,
    ) async {
      await pumpPage(tester, person: ana);

      expect(find.textContaining('Vocês precisam investir'), findsOneWidget);
      expect(find.textContaining('Aos 65 anos, R\$'), findsOneWidget);
      expect(find.text('Patrimônio total projetado'), findsOneWidget);
      expect(find.text('Principal investido'), findsOneWidget);
      expect(find.text('Aposentadoria ideal'), findsOneWidget);
      expect(find.text('Aposentadoria (65)'), findsOneWidget);
      expect(find.text('65 anos'), findsOneWidget);
    });

    testWidgets('mexer num controle atualiza a frase e habilita os botões', (
      tester,
    ) async {
      await pumpPage(tester, person: ana);
      expect(isEnabled(tester, FilledButton, 'Salvar meta'), isFalse);
      expect(isEnabled(tester, TextButton, 'Desfazer'), isFalse);

      await moveSlider(tester, monthlyContributionSlider, 2000);

      expect(find.textContaining('Com R\$ 2.000,00/mês'), findsOneWidget);
      expect(isEnabled(tester, FilledButton, 'Salvar meta'), isTrue);
      expect(isEnabled(tester, TextButton, 'Desfazer'), isTrue);
      expect(retirement.saveCount, 0);
    });

    testWidgets('"Salvar meta" grava o plano e avisa', (tester) async {
      await pumpPage(tester, person: ana);
      await moveSlider(tester, monthlyContributionSlider, 2000);

      await tester.tap(button(FilledButton, 'Salvar meta'));
      await tester.pumpAndSettle();

      expect(retirement.saveCount, 1);
      expect(
        retirement.plan.monthlyContribution,
        const Money.fromCents(200000),
      );
      expect(find.text('Meta de aposentadoria salva'), findsOneWidget);
      expect(isEnabled(tester, FilledButton, 'Salvar meta'), isFalse);
      expect(find.textContaining('Com R\$ 2.000,00/mês'), findsOneWidget);
    });

    testWidgets('"Desfazer" volta ao plano salvo', (tester) async {
      await pumpPage(tester, person: ana);
      await moveSlider(tester, monthlyContributionSlider, 2000);

      await tester.tap(button(TextButton, 'Desfazer'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Com R\$'), findsNothing);
      expect(isEnabled(tester, FilledButton, 'Salvar meta'), isFalse);
      expect(retirement.saveCount, 0);
    });

    testWidgets('a rentabilidade real anda de 0,5 em 0,5 ponto', (
      tester,
    ) async {
      await pumpPage(tester, person: ana);

      await moveSlider(tester, 4, 450);

      expect(find.text('4,5%'), findsOneWidget);
    });

    testWidgets('trocar o intervalo do gráfico filtra as idades', (
      tester,
    ) async {
      await pumpPage(tester, person: ana);
      final allAges = ageTooltips().evaluate().length;
      expect(allAges, greaterThan(30));

      await tester.tap(find.text('2 anos'));
      await tester.pumpAndSettle();
      // Idade atual (38) mais 2 anos: 38, 39 e 40.
      expect(ageTooltips(), findsNWidgets(3));
      // A aposentadoria aos 65 fica fora do intervalo.
      expect(find.text('Aposentadoria (65)'), findsNothing);

      await tester.tap(find.text('Máximo'));
      await tester.pumpAndSettle();
      expect(ageTooltips(), findsNWidgets(allAges));
    });

    testWidgets('o resumo em texto diz em que idade o patrimônio acaba', (
      tester,
    ) async {
      await pumpPage(tester, person: ana);

      expect(
        find.textContaining('Com os saques, o patrimônio acaba aos'),
        findsOneWidget,
      );
    });

    testWidgets(
      'a chave "Negativos" mostra o patrimônio abaixo de zero na dica',
      (tester) async {
        await pumpPage(tester, person: ana);
        String? lastAgeTooltip() {
          final messages = [
            for (final tooltip in tester.widgetList<Tooltip>(
              find.byType(Tooltip),
            ))
              if (tooltip.message?.startsWith('Aos ') ?? false)
                tooltip.message!,
          ];
          return messages.lastOrNull;
        }

        // Sem a chave, o patrimônio para em zero depois de esgotar.
        expect(lastAgeTooltip(), contains('Patrimônio projetado: R\$ 0,00'));

        await tester.tap(find.text('Negativos'));
        await tester.pumpAndSettle();

        expect(lastAgeTooltip(), contains('Patrimônio projetado: -R\$'));

        await tester.tap(find.text('Negativos'));
        await tester.pumpAndSettle();

        expect(lastAgeTooltip(), contains('Patrimônio projetado: R\$ 0,00'));
      },
    );

    testWidgets('patrimônio que já basta diz isso, sem pedir aporte', (
      tester,
    ) async {
      final smallGoal = savedPlan.copyWith(
        desiredIncome: const Money.fromCents(30000),
        otherIncome: Money.zero,
      );
      await pumpPage(tester, person: ana, plan: smallGoal);

      expect(
        find.textContaining('O patrimônio atual já é suficiente'),
        findsOneWidget,
      );
      expect(find.textContaining('Vocês precisam investir'), findsNothing);
    });

    testWidgets('sem renda desejada, pede a renda em vez dos números', (
      tester,
    ) async {
      final noGoal = savedPlan.copyWith(desiredIncome: Money.zero);
      await pumpPage(tester, person: ana, plan: noGoal);

      expect(
        find.text(
          'Informe a renda desejada na aposentadoria para calcular quanto '
          'investir.',
        ),
        findsOneWidget,
      );
      expect(find.byType(Slider), findsNWidgets(5));
    });

    testWidgets('baixar a renda desejada a zero troca a frase', (tester) async {
      await pumpPage(tester, person: ana);

      await moveSlider(tester, desiredIncomeSlider, 0);

      expect(find.textContaining('Informe a renda desejada'), findsOneWidget);
    });

    testWidgets('em janela estreita empilha sem estourar', (tester) async {
      await pumpPage(tester, person: ana, size: const Size(700, 2600));

      expect(tester.takeException(), isNull);
      expect(find.byType(Slider), findsNWidgets(5));
    });
  });

  testWidgets('erro ao carregar oferece tentar de novo', (tester) async {
    await pumpPage(tester, person: ana, failToLoad: true);

    expect(
      find.textContaining('Não foi possível carregar o simulador'),
      findsOneWidget,
    );

    retirement.shouldFail = false;
    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();

    expect(find.byType(Slider), findsNWidgets(5));
  });
}
