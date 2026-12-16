import 'package:alicerce_app/app/session/repositories.dart';
import 'package:alicerce_app/app/theme/app_theme.dart';
import 'package:alicerce_app/features/backup/backup_files.dart';
import 'package:alicerce_app/features/relatorios/relatorios_page.dart';
import 'package:alicerce_app/ui/app_card.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../contas/fake_repositories.dart' show FakePersonRepository;
import '../lancamentos/fake_lancamentos_repositories.dart';

/// Somas prontas, como se viessem do banco; guarda os períodos pedidos.
final class _FakeReportRepository implements ReportRepository {
  _FakeReportRepository({
    this.totals = const [],
    this.tags = const [],
    this.incomes = const [],
    this.fails = false,
  });

  final List<CategoryMonthTotal> totals;
  final List<TagTotal> tags;
  final List<PersonMonthIncome> incomes;
  final bool fails;
  final requestedFrom = <Month>[];

  @override
  Stream<List<int>> watchYearsWithTransactions() {
    if (fails) return Stream.error(StateError('banco indisponível'));
    final years = {for (final total in totals) total.month.year};
    return Stream.value(years.toList()..sort((a, b) => b.compareTo(a)));
  }

  @override
  Stream<List<CategoryMonthTotal>> watchCategoryTotals({
    required Month from,
    required Month to,
  }) {
    requestedFrom.add(from);
    if (fails) return Stream.error(StateError('banco indisponível'));
    return Stream.value([
      for (final total in totals)
        if (!total.month.isBefore(from) && !total.month.isAfter(to)) total,
    ]);
  }

  @override
  Stream<List<PersonMonthIncome>> watchIncomeByPerson({
    required Month from,
    required Month to,
  }) => Stream.value([
    for (final income in incomes)
      if (!income.month.isBefore(from) && !income.month.isAfter(to)) income,
  ]);

  @override
  Stream<List<TagTotal>> watchTagTotals({
    required Month from,
    required Month to,
  }) => Stream.value(tags);
}

final class _FakeFiles implements BackupFiles {
  /// Nome sugerido → conteúdo, dos arquivos salvos.
  final saved = <String, String>{};

  @override
  Future<String?> saveText({
    required String suggestedName,
    required String content,
    required XTypeGroup type,
  }) async {
    saved[suggestedName] = content;
    return r'C:\Relatorios\' + suggestedName;
  }

  @override
  Future<String?> pickBackupText() async => null;

  @override
  Future<String?> pickFolder() async => null;

  @override
  Future<String> saveTextInFolder({
    required String folder,
    required String fileName,
    required String content,
  }) async => '$folder\\$fileName';
}

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  final today = DateTime(2026, 12, 13);
  final october = Month(2026, 10);
  final november = Month(2026, 11);
  final december = Month(2026, 12);

  const ana = Person(id: 'p-ana', name: 'Ana', kind: PersonKind.holder);
  const davi = Person(id: 'p-davi', name: 'Davi', kind: PersonKind.holder);
  const elisa = Person(
    id: 'p-elisa',
    name: 'Elisa',
    kind: PersonKind.dependent,
  );

  const renda = CategoryGroup(
    id: 'g-renda',
    name: 'Renda',
    kind: CategoryGroupKind.income,
    colorHex: '#23864a',
  );
  const obrigatorias = CategoryGroup(
    id: 'g-obrig',
    name: 'Despesas obrigatórias',
    kind: CategoryGroupKind.expense,
    colorHex: '#1f6150',
  );
  const salario = Category(id: 'c-salario', name: 'Salário', group: renda);
  const mercado = Category(
    id: 'c-mercado',
    name: 'Mercado',
    group: obrigatorias,
  );
  const casa = Category(id: 'c-casa', name: 'Casa', group: obrigatorias);

  CategoryMonthTotal total(
    Month month,
    Category category, {
    int incomeCents = 0,
    int expenseCents = 0,
  }) => CategoryMonthTotal(
    month: month,
    categoryId: category.id,
    income: Money.fromCents(incomeCents),
    expense: Money.fromCents(expenseCents),
  );

  final familyTotals = [
    total(october, salario, incomeCents: 1200000),
    total(october, mercado, expenseCents: 180000),
    total(november, salario, incomeCents: 1200000),
    total(november, mercado, expenseCents: 210000),
    total(november, casa, expenseCents: 150000),
    total(december, mercado, expenseCents: 50000),
  ];
  const ferias = TagTotal(
    name: 'Férias',
    income: Money.zero,
    expense: Money.fromCents(250000),
    transactionCount: 3,
  );

  Future<void> pumpPage(
    WidgetTester tester, {
    required ReportRepository reports,
    BackupFiles? files,
    Size size = const Size(1440, 1800),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          reportRepositoryProvider.overrideWithValue(reports),
          personRepositoryProvider.overrideWithValue(
            FakePersonRepository([ana, davi, elisa]),
          ),
          categoryRepositoryProvider.overrideWithValue(
            FakeCategoryRepository([salario, mercado, casa]),
          ),
          clockProvider.overrideWithValue(() => today),
          if (files != null) backupFilesProvider.overrideWithValue(files),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(body: RelatoriosPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('mostra os indicadores só dos meses fechados', (tester) async {
    await pumpPage(
      tester,
      reports: _FakeReportRepository(totals: familyTotals),
    );

    expect(find.text('Média de 2 meses fechados'), findsNWidgets(2));
    expect(find.text('78%'), findsOneWidget);
    expect(find.text('Ótima: 20% ou mais'), findsOneWidget);
    expect(find.text('Outubro de 2026'), findsOneWidget);
    expect(find.text('Resultado de R\$ 10.200,00'), findsOneWidget);
  });

  testWidgets('o fluxo de caixa tem resumo em texto e tabela por mês', (
    tester,
  ) async {
    await pumpPage(
      tester,
      reports: _FakeReportRepository(totals: familyTotals),
    );

    expect(
      find.textContaining(
        'Fluxo de caixa de outubro a dezembro de 2026. Nos meses fechados, '
        'entraram em média R\$ 12.000,00 e saíram R\$ 2.700,00 por mês.',
      ),
      findsOneWidget,
    );
    expect(find.text('em andamento'), findsOneWidget);
    expect(
      find.text('Sem lançamentos antes de outubro de 2026.'),
      findsOneWidget,
    );
  });

  testWidgets('a renda por pessoa mostra a média de cada titular nos meses '
      'fechados', (tester) async {
    PersonMonthIncome income(Month month, Person? person, int cents) =>
        PersonMonthIncome(
          month: month,
          personId: person?.id,
          income: Money.fromCents(cents),
        );
    await pumpPage(
      tester,
      reports: _FakeReportRepository(
        totals: familyTotals,
        incomes: [
          income(october, ana, 1000000),
          income(october, davi, 200000),
          income(november, ana, 1000000),
          income(november, davi, 200000),
          // Mês em andamento: fica de fora da média.
          income(december, ana, 5000000),
        ],
      ),
    );

    expect(find.text('Renda por pessoa'), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Davi'), findsOneWidget);
    expect(find.text('Elisa'), findsNothing);
    expect(find.text('83% da renda'), findsOneWidget);
    expect(find.text('17% da renda'), findsOneWidget);
    final card = find.ancestor(
      of: find.text('Renda por pessoa'),
      matching: find.byType(AppCard),
    );
    expect(
      find.descendant(
        of: card,
        matching: find.textContaining('10.000', findRichText: true),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: card,
        matching: find.textContaining('2.000', findRichText: true),
      ),
      findsOneWidget,
    );
    expect(find.text('Sem titular'), findsNothing);
  });

  testWidgets('a renda sem titular aparece numa linha à parte', (tester) async {
    await pumpPage(
      tester,
      reports: _FakeReportRepository(
        totals: familyTotals,
        incomes: [
          PersonMonthIncome(
            month: october,
            personId: null,
            income: const Money.fromCents(300000),
          ),
          PersonMonthIncome(
            month: november,
            personId: null,
            income: const Money.fromCents(300000),
          ),
        ],
      ),
    );

    expect(find.text('Sem titular'), findsOneWidget);
    expect(find.text('100% da renda'), findsOneWidget);
  });

  testWidgets('sem renda por titular, a tela diz o que fazer', (tester) async {
    await pumpPage(
      tester,
      reports: _FakeReportRepository(totals: familyTotals),
    );

    expect(
      find.textContaining('Escolha o titular nos lançamentos de renda'),
      findsOneWidget,
    );
  });

  testWidgets('a tendência mostra as saídas por categoria com a variação', (
    tester,
  ) async {
    await pumpPage(
      tester,
      reports: _FakeReportRepository(totals: familyTotals),
    );

    expect(find.text('Mercado'), findsOneWidget);
    expect(find.text('Casa'), findsOneWidget);
    expect(find.text('Salário'), findsNothing);
    expect(find.text('+17%'), findsOneWidget);
  });

  testWidgets('"Entradas" troca a tendência para as categorias de renda', (
    tester,
  ) async {
    await pumpPage(
      tester,
      reports: _FakeReportRepository(totals: familyTotals),
    );

    await tester.tap(
      find.descendant(
        of: find.byType(SegmentedButton<TrendSide>),
        matching: find.text('Entradas'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Salário'), findsOneWidget);
    expect(find.text('Mercado'), findsNothing);
  });

  testWidgets('os gastos por tag aparecem com o número de lançamentos', (
    tester,
  ) async {
    await pumpPage(
      tester,
      reports: _FakeReportRepository(totals: familyTotals, tags: [ferias]),
    );

    expect(find.text('Férias'), findsOneWidget);
    expect(find.text('3 lançamentos'), findsOneWidget);
  });

  testWidgets('trocar para 3 meses pede ao banco a partir de setembro', (
    tester,
  ) async {
    final reports = _FakeReportRepository(totals: familyTotals);
    await pumpPage(tester, reports: reports);

    await tester.tap(find.text('3 meses'));
    await tester.pumpAndSettle();

    expect(reports.requestedFrom, [Month(2026, 6), Month(2026, 9)]);
  });

  testWidgets('sem lançamentos, explica e leva a Lançamentos', (tester) async {
    await pumpPage(tester, reports: _FakeReportRepository());

    expect(
      find.textContaining('Eles aparecem quando houver lançamentos'),
      findsOneWidget,
    );
    expect(find.text('Ir para Lançamentos'), findsOneWidget);
    final export = tester.widget<OutlinedButton>(
      find.ancestor(
        of: find.text('Exportar CSV'),
        matching: find.byWidgetPredicate((widget) => widget is OutlinedButton),
      ),
    );
    expect(export.onPressed, isNull);
  });

  testWidgets('erro ao ler o banco diz o que houve e oferece tentar de novo', (
    tester,
  ) async {
    await pumpPage(tester, reports: _FakeReportRepository(fails: true));

    expect(
      find.textContaining('Não foi possível carregar os relatórios.'),
      findsOneWidget,
    );
    expect(find.text('Tentar de novo'), findsOneWidget);
  });

  testWidgets('"Exportar CSV" salva o relatório do período', (tester) async {
    final files = _FakeFiles();
    await pumpPage(
      tester,
      reports: _FakeReportRepository(totals: familyTotals, tags: [ferias]),
      files: files,
    );

    await tester.tap(find.text('Exportar CSV'));
    await tester.pumpAndSettle();

    final content = files.saved['alicerce-relatorio-2026-10-a-2026-12.csv'];
    expect(content, contains('dezembro de 2026 (em andamento);0,00;500,00'));
    expect(content, contains('Férias;3;0,00;2500,00'));
    expect(find.text('Relatório exportado'), findsOneWidget);
  });

  testWidgets('12 meses cabem na janela mínima, com a tabela rolando', (
    tester,
  ) async {
    await pumpPage(
      tester,
      reports: _FakeReportRepository(
        totals: [
          for (
            var month = Month(2025, 12);
            !month.isAfter(december);
            month = month.next
          )
            total(month, mercado, expenseCents: 100000),
        ],
      ),
      size: const Size(1024, 1800),
    );

    await tester.tap(find.text('12 meses'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('dez/25'), findsWidgets);
  });
}
