import 'package:alicerce_app/app/session/repositories.dart';
import 'package:alicerce_app/app/theme/app_theme.dart';
import 'package:alicerce_app/features/backup/backup_files.dart';
import 'package:alicerce_app/features/relatorios/relatorios_page.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import '../contas/fake_repositories.dart'
    show FakeAccountRepository, FakePersonRepository;
import '../investimentos/fake_investment_repository.dart';
import '../lancamentos/fake_lancamentos_repositories.dart';
import '../patrimonio/fake_patrimonio_repositories.dart';

/// Somas prontas, como se viessem do banco.
final class _FakeReportRepository implements ReportRepository {
  _FakeReportRepository(this.totals, {this.incomes = const []});

  final List<CategoryMonthTotal> totals;
  final List<PersonMonthIncome> incomes;

  @override
  Stream<List<int>> watchYearsWithTransactions() {
    final years = {for (final total in totals) total.month.year};
    return Stream.value(years.toList()..sort((a, b) => b.compareTo(a)));
  }

  @override
  Stream<List<CategoryMonthTotal>> watchCategoryTotals({
    required Month from,
    required Month to,
  }) => Stream.value([
    for (final total in totals)
      if (!total.month.isBefore(from) && !total.month.isAfter(to)) total,
  ]);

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
  }) => Stream.value(const []);
}

final class _FakeFiles implements BackupFiles {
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

  const ana = Person(id: 'p-ana', name: 'Ana', kind: PersonKind.holder);
  const davi = Person(id: 'p-davi', name: 'Davi', kind: PersonKind.holder);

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

  final totals2025 = [
    for (var number = 1; number <= 12; number++)
      total(Month(2025, number), salario, incomeCents: 1000000),
    total(Month(2025, 3), mercado, expenseCents: 250050),
    total(Month(2025, 4), mercado, expenseCents: 100000),
  ];
  final totals2026 = [
    total(Month(2026, 1), salario, incomeCents: 1100000),
    total(Month(2026, 1), mercado, expenseCents: 300000),
  ];

  final cdb = Investment(
    id: 'cdb',
    accountId: 'conta-inter',
    product: 'CDB 110% CDI',
    assetClass: AssetClass.cdb,
    category: AssetCategory.fixedIncome,
    liquidity: Liquidity.daily,
    goal: InvestmentGoal.unallocated,
    balance: const Money.fromCents(1100000),
    balanceUpdatedAt: DateTime.utc(2026, 12, 1),
  );

  Future<void> pumpAnnual(
    WidgetTester tester, {
    List<CategoryMonthTotal>? totals,
    List<PersonMonthIncome> incomes = const [],
    _FakeFiles? files,
    Size size = const Size(1440, 2400),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final investments = FakeInvestmentRepository([cdb])
      ..seedHistory([
        InvestmentBalance(
          investmentId: 'cdb',
          date: DateTime(2025, 12, 20),
          balance: const Money.fromCents(900000),
        ),
        InvestmentBalance(
          investmentId: 'cdb',
          date: DateTime(2026, 12, 1),
          balance: const Money.fromCents(1100000),
        ),
      ]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          reportRepositoryProvider.overrideWithValue(
            _FakeReportRepository(
              totals ?? [...totals2025, ...totals2026],
              incomes: incomes,
            ),
          ),
          personRepositoryProvider.overrideWithValue(
            FakePersonRepository([ana, davi]),
          ),
          categoryRepositoryProvider.overrideWithValue(
            FakeCategoryRepository([salario, mercado]),
          ),
          investmentRepositoryProvider.overrideWithValue(investments),
          accountRepositoryProvider.overrideWithValue(
            FakeAccountRepository([
              Account(
                id: 'conta-inter',
                institution: 'Inter',
                type: AccountType.investment,
                colorHex: '#ff7a00',
                initials: 'IN',
                balance: Money.zero,
              ),
            ]),
          ),
          netWorthSnapshotRepositoryProvider.overrideWithValue(
            FakeNetWorthSnapshotRepository([
              NetWorthSnapshot(
                month: Month(2025, 12),
                assets: const Money.fromCents(5000000),
                debts: const Money.fromCents(1000000),
              ),
            ]),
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
    await tester.tap(find.text('Anual'));
    await tester.pumpAndSettle();
  }

  testWidgets('abre no ano de hoje, em andamento, com os totais até agora', (
    tester,
  ) async {
    await pumpAnnual(tester);

    expect(find.text('2026'), findsOneWidget);
    expect(find.text('De janeiro até hoje'), findsNWidgets(2));
    expect(find.text('Total de 2026'), findsOneWidget);
    expect(find.text('em andamento'), findsOneWidget);
  });

  testWidgets('a seta volta para o ano anterior e soma o ano todo', (
    tester,
  ) async {
    await pumpAnnual(tester);

    await tester.tap(find.byTooltip('Ano anterior'));
    await tester.pumpAndSettle();

    expect(find.text('2025'), findsOneWidget);
    expect(find.text('Total de 2025'), findsOneWidget);
    expect(find.text('No ano todo'), findsNWidgets(2));
    expect(find.text('R\$ 120.000,00'), findsWidgets);
    expect(find.text('R\$ 3.500,50'), findsWidgets);
  });

  testWidgets('sem ano anterior com lançamentos, a seta fica desligada', (
    tester,
  ) async {
    await pumpAnnual(tester, totals: totals2026);

    final previous = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, LucideIcons.chevronLeft),
    );
    expect(previous.onPressed, isNull);
  });

  testWidgets('mostra as categorias por classificação e o patrimônio em '
      '31/12', (tester) async {
    await pumpAnnual(tester);
    await tester.tap(find.byTooltip('Ano anterior'));
    await tester.pumpAndSettle();

    expect(find.text('Entradas por categoria'), findsOneWidget);
    expect(find.text('Saídas por categoria'), findsOneWidget);
    expect(find.text('Despesas obrigatórias'), findsOneWidget);
    expect(find.text('Mercado'), findsOneWidget);
    expect(find.text('Patrimônio e investimentos em 31/12'), findsOneWidget);
    expect(find.text('CDB 110% CDI'), findsOneWidget);
    expect(find.text('Inter'), findsOneWidget);
    expect(find.text('R\$ 40.000,00'), findsOneWidget);
  });

  testWidgets('a renda por titular soma o ano de cada um', (tester) async {
    await pumpAnnual(
      tester,
      incomes: [
        PersonMonthIncome(
          month: Month(2026, 1),
          personId: ana.id,
          income: const Money.fromCents(800000),
        ),
        PersonMonthIncome(
          month: Month(2026, 1),
          personId: davi.id,
          income: const Money.fromCents(300000),
        ),
      ],
    );

    expect(find.text('Renda por titular'), findsOneWidget);
    expect(find.text('73% da renda'), findsOneWidget);
    expect(find.text('27% da renda'), findsOneWidget);
  });

  testWidgets('ano sem lançamentos explica o que aparece aqui', (tester) async {
    await pumpAnnual(tester, totals: totals2025);

    expect(
      find.textContaining('Ele aparece quando houver lançamentos em 2026'),
      findsOneWidget,
    );
    expect(find.text('Ir para Lançamentos'), findsOneWidget);
  });

  testWidgets('exportar grava o CSV do ano', (tester) async {
    final files = _FakeFiles();
    await pumpAnnual(tester, files: files);
    await tester.tap(find.byTooltip('Ano anterior'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Exportar CSV'));
    await tester.pumpAndSettle();

    final content = files.saved['alicerce-relatorio-anual-2025.csv'];
    expect(content, contains('Resumo de 2025'));
    expect(content, contains('Despesas obrigatórias;Mercado;3500,50'));
    expect(content, contains('CDB 110% CDI;Inter;0,00;9000,00'));
    expect(find.text('Relatório anual exportado'), findsOneWidget);
  });

  testWidgets('cabe na janela mínima', (tester) async {
    await pumpAnnual(tester, size: const Size(1024, 2400));

    expect(tester.takeException(), isNull);
  });
}
