import 'package:alicerce_app/app/session/repositories.dart';
import 'package:alicerce_app/app/theme/app_theme.dart';
import 'package:alicerce_app/features/protecao/protecao_page.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import '../contas/fake_repositories.dart';
import '../investimentos/fake_investment_repository.dart';
import '../patrimonio/fake_patrimonio_repositories.dart';
import 'fake_protection_repositories.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  const ana = Person(id: 'p-ana', name: 'Ana', kind: PersonKind.holder);
  const davi = Person(id: 'p-davi', name: 'Davi', kind: PersonKind.holder);
  const elisa = Person(
    id: 'p-elisa',
    name: 'Elisa',
    kind: PersonKind.dependent,
  );

  const anaNeed = ProtectionNeed(
    personId: 'p-ana',
    education: Money.fromCents(10000000),
    lifestyleMonthly: Money.fromCents(500000),
    lifestyleYears: 2,
    succession: Money.fromCents(5000000),
  );
  final anaLifePolicy = InsurancePolicy(
    id: 'vida-ana',
    insurer: 'Porto',
    type: InsuranceType.life,
    coverage: const Money.fromCents(8000000),
    premium: const Money.fromCents(18900),
    insuredPersonId: 'p-ana',
    renewalDate: DateTime(2027, 3, 10),
  );
  const daviAutoPolicy = InsurancePolicy(
    id: 'auto-davi',
    insurer: 'SulAmérica',
    type: InsuranceType.auto,
    coverage: Money.fromCents(6000000),
    premium: Money.fromCents(26700),
    insuredPersonId: 'p-davi',
  );
  const homePolicy = InsurancePolicy(
    id: 'casa',
    insurer: 'Azul',
    type: InsuranceType.home,
    coverage: Money.fromCents(40000000),
    premium: Money.fromCents(9000),
  );

  Future<void> pumpPage(
    WidgetTester tester, {
    FakeInsurancePolicyRepository? policies,
    FakeProtectionNeedRepository? needs,
    List<Possession> possessions = const [],
  }) async {
    tester.view.physicalSize = const Size(1440, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          personRepositoryProvider.overrideWithValue(
            FakePersonRepository(const [ana, davi, elisa]),
          ),
          insurancePolicyRepositoryProvider.overrideWithValue(
            policies ?? FakeInsurancePolicyRepository(),
          ),
          protectionNeedRepositoryProvider.overrideWithValue(
            needs ?? FakeProtectionNeedRepository(),
          ),
          possessionRepositoryProvider.overrideWithValue(
            FakePossessionRepository(possessions),
          ),
          debtRepositoryProvider.overrideWithValue(FakeDebtRepository()),
          investmentRepositoryProvider.overrideWithValue(
            FakeInvestmentRepository(const []),
          ),
          accountRepositoryProvider.overrideWithValue(
            FakeAccountRepository(const []),
          ),
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 15)),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(body: ProtecaoPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openTab(WidgetTester tester, String name) async {
    await tester.tap(
      find.descendant(
        of: find.byType(SegmentedButton<String>),
        matching: find.text(name),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('sem nada cadastrado, explica o que fazer nos dois cartões', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(find.text('Proteção de vida total'), findsOneWidget);
    expect(
      find.textContaining('Ainda não há cobertura necessária configurada'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Vocês ainda não têm apólices cadastradas'),
      findsOneWidget,
    );
    expect(find.text('Configurar cobertura'), findsNothing);
  });

  testWidgets('as abas são a família e os titulares, sem dependentes', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(
      find.widgetWithText(SegmentedButton<String>, 'Família'),
      findsOneWidget,
    );
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Davi'), findsOneWidget);
    expect(find.text('Elisa'), findsNothing);
  });

  testWidgets('família: necessidade, cobertura atual e o que falta', (
    tester,
  ) async {
    await pumpPage(
      tester,
      needs: FakeProtectionNeedRepository([anaNeed]),
      policies: FakeInsurancePolicyRepository([anaLifePolicy, daviAutoPolicy]),
    );

    // 100.000 + 5.000 × 12 × 2 + 50.000 = R$ 270.000,00; cobre R$ 80.000,00.
    expect(
      find.bySemanticsLabel(RegExp(r'Cobertura necessária R\$ 270\.000,00')),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp(r'30%')), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'Descoberto R\$ 190\.000,00')),
      findsOneWidget,
    );
  });

  testWidgets('cada bloco mostra quanto da cobertura atual cai nele', (
    tester,
  ) async {
    await pumpPage(
      tester,
      needs: FakeProtectionNeedRepository([anaNeed]),
      policies: FakeInsurancePolicyRepository([anaLifePolicy]),
    );

    // R$ 80.000 de apólice preenchem a educação (R$ 100.000) em 80%; o padrão
    // de vida e a sucessão ficam sem cobertura.
    expect(
      find.bySemanticsLabel(r'Coberto R$ 80.000,00 (80%)'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(r'Coberto R$ 0,00 (0%)'), findsNWidgets(2));
  });

  testWidgets('apólice que não é de vida não entra na cobertura atual', (
    tester,
  ) async {
    await pumpPage(
      tester,
      needs: FakeProtectionNeedRepository([anaNeed]),
      policies: FakeInsurancePolicyRepository([daviAutoPolicy, homePolicy]),
    );

    expect(
      find.bySemanticsLabel(RegExp(r'Cobertura atual R\$ 0,00, 0%')),
      findsOneWidget,
    );
  });

  testWidgets('cobertura maior que a necessidade diz que está tudo coberto', (
    tester,
  ) async {
    await pumpPage(
      tester,
      needs: FakeProtectionNeedRepository([
        const ProtectionNeed(
          personId: 'p-ana',
          education: Money.fromCents(5000000),
        ),
      ]),
      policies: FakeInsurancePolicyRepository([anaLifePolicy]),
    );

    expect(find.text('Tudo coberto'), findsOneWidget);
  });

  testWidgets('aba do titular mostra só as apólices dele e os botões', (
    tester,
  ) async {
    await pumpPage(
      tester,
      needs: FakeProtectionNeedRepository([anaNeed]),
      policies: FakeInsurancePolicyRepository([
        anaLifePolicy,
        daviAutoPolicy,
        homePolicy,
      ]),
    );
    expect(find.text('Porto · Vida'), findsOneWidget);
    expect(find.text('SulAmérica · Auto'), findsOneWidget);
    expect(find.text('Azul · Residencial'), findsOneWidget);

    await openTab(tester, 'Ana');

    expect(find.text('Proteção de vida · Ana'), findsOneWidget);
    expect(find.text('Porto · Vida'), findsOneWidget);
    expect(find.text('SulAmérica · Auto'), findsNothing);
    expect(find.text('Azul · Residencial'), findsNothing);
    expect(find.text('Configurar cobertura'), findsNWidgets(3));
  });

  testWidgets('a apólice mostra segurado, prêmio e renovação', (tester) async {
    await pumpPage(
      tester,
      policies: FakeInsurancePolicyRepository([anaLifePolicy, homePolicy]),
    );

    expect(
      find.text('Ana · R\$ 189,00/mês · renova 10/03/2027'),
      findsOneWidget,
    );
    expect(find.text('Toda a família · R\$ 90,00/mês'), findsOneWidget);
  });

  testWidgets('soma os prêmios mensais das apólices da aba', (tester) async {
    await pumpPage(
      tester,
      policies: FakeInsurancePolicyRepository([anaLifePolicy, daviAutoPolicy]),
    );

    // 189,00 + 267,00 = 456,00
    expect(find.bySemanticsLabel(RegExp(r'R\$ 456,00')), findsOneWidget);
  });

  testWidgets('configura a educação dos dependentes de um titular', (
    tester,
  ) async {
    final needs = FakeProtectionNeedRepository();
    await pumpPage(tester, needs: needs);
    await openTab(tester, 'Ana');

    await tester.tap(find.text('Configurar cobertura').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(
        TextFormField,
        'Valor para custear a educação dos dependentes',
      ),
      '80000,00',
    );
    await tester.tap(find.text('Salvar cobertura'));
    await tester.pumpAndSettle();

    final saved = needs.needs.single;
    expect(saved.personId, 'p-ana');
    expect(saved.education, const Money.fromCents(8000000));
    expect(find.text('Salvar cobertura'), findsNothing);
  });

  testWidgets('padrão de vida mostra a conta antes de salvar', (tester) async {
    final needs = FakeProtectionNeedRepository();
    await pumpPage(tester, needs: needs);
    await openTab(tester, 'Davi');

    await tester.tap(find.text('Configurar cobertura').at(1));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Renda mensal a repor'),
      '6000,00',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Por quantos anos'),
      '5',
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Cobertura para o padrão de vida: R\$ 360.000,00'),
      findsOneWidget,
    );

    await tester.tap(find.text('Salvar cobertura'));
    await tester.pumpAndSettle();

    final saved = needs.needs.single;
    expect(saved.lifestyleMonthly, const Money.fromCents(600000));
    expect(saved.lifestyleYears, 5);
    expect(saved.lifestyle, const Money.fromCents(36000000));
  });

  testWidgets('mais de 60 anos de reposição não salva e avisa no campo', (
    tester,
  ) async {
    final needs = FakeProtectionNeedRepository();
    await pumpPage(tester, needs: needs);
    await openTab(tester, 'Ana');

    await tester.tap(find.text('Configurar cobertura').at(1));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Por quantos anos'),
      '61',
    );
    await tester.tap(find.text('Salvar cobertura'));
    await tester.pumpAndSettle();

    expect(find.text('Informe de 0 a 60 anos.'), findsOneWidget);
    expect(needs.needs, isEmpty);
  });

  testWidgets(
    'sucessão já vem com 15% do patrimônio dividido entre titulares',
    (tester) async {
      final needs = FakeProtectionNeedRepository();
      await pumpPage(
        tester,
        needs: needs,
        possessions: [
          const Possession(
            id: 'casa',
            type: PossessionType.realEstate,
            name: 'Apartamento',
            value: Money.fromCents(100000000),
          ),
        ],
      );
      await openTab(tester, 'Ana');

      await tester.tap(find.text('Configurar cobertura').at(2));
      await tester.pumpAndSettle();

      // 15% de R$ 1.000.000,00 ÷ 2 titulares.
      expect(find.textContaining('R\$ 75.000,00'), findsOneWidget);
      await tester.tap(find.text('Salvar cobertura'));
      await tester.pumpAndSettle();
      expect(needs.needs.single.succession, const Money.fromCents(7500000));
    },
  );

  testWidgets('sem patrimônio, a sucessão explica como ver a sugestão', (
    tester,
  ) async {
    await pumpPage(tester);
    await openTab(tester, 'Ana');

    await tester.tap(find.text('Configurar cobertura').at(2));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Cadastre bens e investimentos'),
      findsOneWidget,
    );
  });

  testWidgets('cadastra uma apólice de vida para o titular da aba', (
    tester,
  ) async {
    final policies = FakeInsurancePolicyRepository();
    await pumpPage(tester, policies: policies);
    await openTab(tester, 'Davi');

    await tester.tap(find.widgetWithText(FilledButton, 'Adicionar apólice'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Seguradora'),
      'Porto',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Capital segurado'),
      '500000,00',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Prêmio mensal'),
      '189,00',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Renovação'),
      '10/03/2027',
    );
    await tester.tap(find.text('Salvar apólice'));
    await tester.pumpAndSettle();

    final saved = policies.policies.single;
    expect(saved.insurer, 'Porto');
    expect(saved.type, InsuranceType.life);
    expect(saved.insuredPersonId, 'p-davi');
    expect(saved.coverage, const Money.fromCents(50000000));
    expect(saved.premium, const Money.fromCents(18900));
    expect(saved.renewalDate, DateTime(2027, 3, 10));
    expect(find.text('Nova apólice'), findsNothing);
  });

  testWidgets('apólice sem seguradora não salva e mostra o problema', (
    tester,
  ) async {
    final policies = FakeInsurancePolicyRepository();
    await pumpPage(tester, policies: policies);

    await tester.tap(find.widgetWithText(FilledButton, 'Adicionar apólice'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar apólice'));
    await tester.pumpAndSettle();

    expect(find.text('Informe a seguradora.'), findsOneWidget);
    expect(policies.policies, isEmpty);
  });

  testWidgets('excluir uma apólice oferece desfazer', (tester) async {
    final policies = FakeInsurancePolicyRepository([anaLifePolicy]);
    await pumpPage(tester, policies: policies);

    await tester.tap(find.byTooltip('Editar apólice Porto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Excluir'));
    await tester.pumpAndSettle();

    expect(policies.policies, isEmpty);
    expect(find.text('Apólice Porto excluída.'), findsOneWidget);

    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();

    expect(policies.policies, hasLength(1));
  });

  testWidgets('se as apólices não carregam, diz o que houve e oferece tentar', (
    tester,
  ) async {
    await pumpPage(
      tester,
      policies: FakeInsurancePolicyRepository()..shouldFail = true,
    );

    expect(
      find.textContaining('Não foi possível carregar a proteção'),
      findsOneWidget,
    );
    expect(find.text('Tentar de novo'), findsOneWidget);
  });
}
