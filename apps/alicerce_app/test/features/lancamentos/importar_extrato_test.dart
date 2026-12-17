import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:alicerce_app/app/session/repositories.dart';
import 'package:alicerce_app/app/theme/app_theme.dart';
import 'package:alicerce_app/features/lancamentos/importacao/statement_file_picker.dart';
import 'package:alicerce_app/features/lancamentos/importacao/widgets/import_default_destination_field.dart';
import 'package:alicerce_app/features/lancamentos/lancamentos_page.dart';
import 'package:alicerce_app/features/lancamentos/widgets/payment_means_field.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../contas/fake_repositories.dart';
import 'fake_lancamentos_repositories.dart';

const _nubankCsv = '''
Data,Valor,Identificador,Descrição
05/12/2026,-25.00,id-1,Padaria Pão Quente
06/12/2026,3500.00,id-2,Salário
''';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  const ana = Person(id: 'p-ana', name: 'Ana', kind: PersonKind.holder);
  final today = DateTime(2026, 12, 13);
  final nubank = Account(
    id: 'conta-nubank',
    institution: 'Nubank',
    type: AccountType.checking,
    colorHex: '#820ad1',
    initials: 'NU',
    balance: const Money.fromCents(331839),
  );
  final inter = Account(
    id: 'conta-inter',
    institution: 'Inter',
    type: AccountType.checking,
    colorHex: '#ff7a00',
    initials: 'IN',
    balance: const Money.fromCents(100000),
  );
  // Um lançamento no mês evita o estado "mês vazio", que também tem um
  // botão "Importar extrato".
  final existing = Transaction(
    id: 'tx-existente',
    date: DateTime(2026, 12, 2),
    amount: const Money.fromCents(-9000),
    means: AccountMeans(nubank.id),
    description: 'Luz',
  );

  PickedStatementFile file(String text, {String name = 'extrato.csv'}) =>
      PickedStatementFile(
        name: name,
        bytes: Uint8List.fromList(utf8.encode(text)),
      );

  Future<void> pumpPage(
    WidgetTester tester, {
    required FakeStatementImportRepository imports,
    PickedStatementFile? picked,
    List<Account>? accounts,
    FakeAccountRepository? accountRepository,
  }) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          personRepositoryProvider.overrideWithValue(
            FakePersonRepository([ana]),
          ),
          accountRepositoryProvider.overrideWithValue(
            accountRepository ?? FakeAccountRepository(accounts ?? [nubank]),
          ),
          creditCardRepositoryProvider.overrideWithValue(
            FakeCreditCardRepository(),
          ),
          categoryRepositoryProvider.overrideWithValue(
            FakeCategoryRepository(const []),
          ),
          transactionRepositoryProvider.overrideWithValue(
            FakeTransactionRepository([existing]),
          ),
          categorizationRuleRepositoryProvider.overrideWithValue(
            FakeCategorizationRuleRepository(),
          ),
          statementImportRepositoryProvider.overrideWithValue(imports),
          statementFilePickerProvider.overrideWithValue(() async => picked),
          clockProvider.overrideWithValue(() => today),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(body: LancamentosPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openPanelAndPickFile(WidgetTester tester) async {
    await tester.tap(find.text('Importar extrato'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Escolher arquivo'));
    await tester.pumpAndSettle();
  }

  testWidgets('mostra a prévia do arquivo e importa os lançamentos novos', (
    tester,
  ) async {
    final imports = FakeStatementImportRepository();
    await pumpPage(tester, imports: imports, picked: file(_nubankCsv));

    await openPanelAndPickFile(tester);

    expect(find.text('extrato.csv'), findsOneWidget);
    expect(find.text('Lido como Nubank (conta)'), findsOneWidget);
    expect(find.text('05/12/2026 a 06/12/2026'), findsOneWidget);
    expect(find.text('Padaria Pão Quente'), findsOneWidget);

    await tester.tap(find.text('Importar 2 lançamentos'));
    await tester.pumpAndSettle();

    expect(imports.importedInto, AccountMeans(nubank.id));
    expect(imports.importedEntries.map((e) => e.amount.cents), [-2500, 350000]);
    expect(find.text('Lido como Nubank (conta)'), findsNothing);
    expect(
      find.text('2 lançamentos importados · 2 sem categoria'),
      findsOneWidget,
    );
    expect(find.text('Categorizar'), findsOneWidget);
  });

  testWidgets('conta os já importados e importa só os novos', (tester) async {
    final imports = FakeStatementImportRepository(
      knownDescriptions: {'Padaria Pão Quente'},
    );
    await pumpPage(tester, imports: imports, picked: file(_nubankCsv));

    await openPanelAndPickFile(tester);

    expect(find.text('Já importados (não se repetem)'), findsOneWidget);
    await tester.tap(find.text('Importar 1 lançamento'));
    await tester.pumpAndSettle();
    expect(imports.importedEntries.single.description, 'Salário');
    expect(
      find.text('1 lançamento importado · 1 já existia · 1 sem categoria'),
      findsOneWidget,
    );
  });

  testWidgets('quando tudo já foi importado, não deixa importar', (
    tester,
  ) async {
    final imports = FakeStatementImportRepository(
      knownDescriptions: {'Padaria Pão Quente', 'Salário'},
      isFileAlreadyImported: true,
    );
    await pumpPage(tester, imports: imports, picked: file(_nubankCsv));

    await openPanelAndPickFile(tester);

    expect(
      find.textContaining('Este arquivo já foi importado'),
      findsOneWidget,
    );
    expect(
      find.text('Todos os lançamentos deste arquivo já estão no Alicerce.'),
      findsOneWidget,
    );
    final importButton = tester.widget<FilledButton>(
      find.byWidgetPredicate(
        (widget) =>
            widget is FilledButton &&
            widget.child is Text &&
            (widget.child! as Text).data == 'Nada novo para importar',
      ),
    );
    expect(importButton.onPressed, isNull);
  });

  testWidgets('inverter sinais troca saída por entrada antes de importar', (
    tester,
  ) async {
    final imports = FakeStatementImportRepository();
    await pumpPage(tester, imports: imports, picked: file(_nubankCsv));
    await openPanelAndPickFile(tester);

    await tester.tap(find.text('Inverter sinais'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Importar 2 lançamentos'));
    await tester.pumpAndSettle();

    expect(imports.importedEntries.map((e) => e.amount.cents), [2500, -350000]);
  });

  testWidgets(
    'arquivo de outro tipo explica o problema e deixa escolher outro',
    (tester) async {
      await pumpPage(
        tester,
        imports: FakeStatementImportRepository(),
        picked: file('qualquer coisa', name: 'extrato.pdf'),
      );

      await openPanelAndPickFile(tester);

      expect(
        find.textContaining('não é um extrato que o Alicerce lê'),
        findsOne,
      );
      expect(find.text('Escolher arquivo'), findsOneWidget);
    },
  );

  testWidgets('CSV sem as colunas esperadas é recusado com explicação', (
    tester,
  ) async {
    await pumpPage(
      tester,
      imports: FakeStatementImportRepository(),
      picked: file('Nome,Idade\nAna,30\n'),
    );

    await openPanelAndPickFile(tester);

    expect(find.textContaining('colunas de data, descrição e valor'), findsOne);
  });

  testWidgets('linhas com problema aparecem com o número da linha', (
    tester,
  ) async {
    await pumpPage(
      tester,
      imports: FakeStatementImportRepository(),
      picked: file('''
Data,Valor,Identificador,Descrição
31/02/2026,-25.00,id-1,Data que não existe
06/12/2026,-10.00,id-2,Boa
'''),
    );

    await openPanelAndPickFile(tester);

    expect(find.textContaining('1 linha ignorada'), findsOneWidget);
    expect(find.textContaining('Linha 2: Data inválida'), findsOneWidget);
  });

  testWidgets('com duas contas, só escolhe o arquivo depois do destino', (
    tester,
  ) async {
    await pumpPage(
      tester,
      imports: FakeStatementImportRepository(),
      picked: file(_nubankCsv),
      accounts: [nubank, inter],
    );

    await tester.tap(find.text('Importar extrato'));
    await tester.pumpAndSettle();

    expect(find.text('Escolha primeiro a conta ou o cartão.'), findsOneWidget);
    final pickButton = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Escolher arquivo'),
        matching: find.bySubtype<FilledButton>(),
      ),
    );
    expect(pickButton.onPressed, isNull);
  });

  PickedStatementFile spreadsheet() => PickedStatementFile(
    name: 'Financeiro 2026.xlsx',
    bytes: File('../../docs/referencia/Financeiro 2026.xlsx').readAsBytesSync(),
  );

  const nubankOfAna = 'Nubank · Ana';
  const nubankOfDavi = 'Nubank · Davi';
  const c6OfDavi = 'C6 Bank · Davi';

  testWidgets('planilha sem contas cadastradas: mostra as identificadas, cria '
      'e põe cada lançamento na sua', (tester) async {
    final imports = FakeStatementImportRepository();
    final accounts = FakeAccountRepository();
    await pumpPage(
      tester,
      imports: imports,
      picked: spreadsheet(),
      accountRepository: accounts,
    );

    await openPanelAndPickFile(tester);
    expect(find.text('Contas encontradas no arquivo'), findsOneWidget);
    expect(find.text(nubankOfAna), findsOneWidget);
    expect(find.text(nubankOfDavi), findsOneWidget);
    expect(find.text(c6OfDavi), findsOneWidget);

    // Os lançamentos que não dizem a conta precisam de uma escolha.
    await tester.tap(find.text('Salvar contas e continuar'));
    await tester.pumpAndSettle();
    expect(
      find.text('Escolha a conta destes lançamentos.').hitTestable(),
      findsOneWidget,
    );
    expect(accounts.accounts, isEmpty);

    final defaultField = find.byType(ImportDefaultDestinationField);
    await tester.ensureVisible(defaultField);
    await tester.pumpAndSettle();
    await tester.tap(defaultField);
    await tester.pumpAndSettle();
    await tester.tap(find.text(nubankOfDavi).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar contas e continuar'));
    await tester.pumpAndSettle();

    expect(accounts.accounts.map((account) => account.displayName), [
      nubankOfAna,
      nubankOfDavi,
      c6OfDavi,
    ]);
    expect(accounts.accounts.first.ownerPersonId, ana.id);

    final importButton = find.text('Importar 34 lançamentos');
    await tester.ensureVisible(importButton);
    await tester.tap(importButton);
    await tester.pumpAndSettle();
    final countByAccount = {
      for (final account in accounts.accounts)
        account.displayName:
            imports.importedByMeans[AccountMeans(account.id)]?.length,
    };
    expect(countByAccount, {nubankOfAna: 1, nubankOfDavi: 32, c6OfDavi: 1});
  });

  testWidgets('planilha com as contas já cadastradas vai direto à prévia', (
    tester,
  ) async {
    Account registered(String id, String institution, String nickname) =>
        Account(
          id: id,
          institution: institution,
          nickname: nickname,
          type: AccountType.checking,
          colorHex: '#820ad1',
          initials: 'XX',
          balance: Money.zero,
        );
    await pumpPage(
      tester,
      imports: FakeStatementImportRepository(),
      picked: spreadsheet(),
      accounts: [
        registered('a-1', 'Nubank', 'Ana'),
        registered('a-2', 'Nubank', 'Davi'),
        registered('a-3', 'C6', 'Davi'),
      ],
    );

    await tester.tap(find.text('Importar extrato'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PaymentMeansField));
    await tester.pumpAndSettle();
    await tester.tap(find.text(nubankOfDavi).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Escolher arquivo'));
    await tester.pumpAndSettle();

    expect(find.text('Contas encontradas no arquivo'), findsNothing);
    expect(find.text('Financeiro 2026.xlsx'), findsOneWidget);
    expect(find.text('32 lançamentos'), findsOneWidget);
  });

  testWidgets('extrato sem conta cadastrada: sugere o banco e cria a conta', (
    tester,
  ) async {
    final imports = FakeStatementImportRepository();
    final accounts = FakeAccountRepository();
    await pumpPage(
      tester,
      imports: imports,
      picked: file(_nubankCsv),
      accountRepository: accounts,
    );

    await openPanelAndPickFile(tester);
    expect(find.text('De qual conta é este arquivo?'), findsOneWidget);
    await tester.tap(find.text('Salvar contas e continuar'));
    await tester.pumpAndSettle();

    expect(accounts.accounts.single.institution, 'Nubank');
    await tester.tap(find.text('Importar 2 lançamentos'));
    await tester.pumpAndSettle();
    expect(imports.importedInto, AccountMeans(accounts.accounts.single.id));
  });

  testWidgets('cancelar o formulário de contas não cria nada', (tester) async {
    final accounts = FakeAccountRepository();
    await pumpPage(
      tester,
      imports: FakeStatementImportRepository(),
      picked: spreadsheet(),
      accountRepository: accounts,
    );

    await openPanelAndPickFile(tester);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(accounts.accounts, isEmpty);
    expect(find.text('Contas encontradas no arquivo'), findsNothing);
    expect(find.text('Escolher arquivo'), findsOneWidget);
  });
}
