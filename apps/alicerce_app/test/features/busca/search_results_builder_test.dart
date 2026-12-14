import 'package:alicerce_app/app/commands/app_command.dart';
import 'package:alicerce_app/app/navigation/destinations.dart';
import 'package:alicerce_app/features/busca/search_result.dart';
import 'package:alicerce_app/features/busca/search_results_builder.dart';
import 'package:alicerce_app/features/lancamentos/payment_means_option.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  const obrigatorias = CategoryGroup(
    id: 'g-obrig',
    name: 'Despesas obrigatórias',
    kind: CategoryGroupKind.expense,
    colorHex: '#1f6150',
  );
  const mercado = Category(
    id: 'c-mercado',
    name: 'Mercado',
    description: 'Padaria, feira, supermercado',
    iconName: 'cart',
    group: obrigatorias,
  );
  const saude = Category(
    id: 'c-saude',
    name: 'Saúde',
    iconName: 'heart',
    group: obrigatorias,
  );
  const nubank = PaymentMeansOption(
    means: AccountMeans('conta-nubank'),
    label: 'Nubank',
    colorHex: '#820ad1',
    initials: 'NU',
  );
  const platinum = PaymentMeansOption(
    means: CardMeans('cartao-platinum'),
    label: 'Nubank Platinum final 7772',
    colorHex: '#820ad1',
  );
  final padaria = Transaction(
    id: 'tx-padaria',
    date: DateTime(2026, 11, 20),
    amount: const Money.fromCents(-2500),
    means: const AccountMeans('conta-nubank'),
    merchant: 'Padaria Pão Quente',
    description: 'Pães e frios',
  );

  List<SearchResult> build(
    String query, {
    List<Transaction> transactions = const [],
  }) => buildSearchResults(
    query: query,
    categories: const [mercado, saude],
    meansOptions: const [nubank, platinum],
    transactions: transactions,
  );

  List<String> titlesIn(List<SearchResult> results, SearchSection section) => [
    for (final result in results)
      if (result.section == section) result.title,
  ];

  test('sem texto, mostra as ações e todas as telas, nada mais', () {
    final results = build('');

    expect(
      titlesIn(results, SearchSection.screens),
      hasLength(Destination.values.length),
    );
    expect(
      titlesIn(results, SearchSection.actions),
      contains('Novo lançamento'),
    );
    expect(results.map((result) => result.section).toSet(), {
      SearchSection.screens,
      SearchSection.actions,
    });
  });

  test(
    'o texto filtra telas e ações sem diferenciar acento nem maiúsculas',
    () {
      final results = build('LANCAMENTOS');

      // "Categorias" também aparece: o detalhe dela fala em lançamentos.
      expect(titlesIn(results, SearchSection.screens), [
        'Lançamentos',
        'Categorias',
      ]);
      expect(titlesIn(results, SearchSection.actions), isEmpty);
    },
  );

  test('o texto também acha pelo detalhe da tela', () {
    final results = build('aposentadoria');

    expect(titlesIn(results, SearchSection.screens), ['Futuro']);
  });

  test('categoria é achada pelo nome ou pela descrição', () {
    expect(titlesIn(build('saude'), SearchSection.categories), ['Saúde']);
    expect(titlesIn(build('feira'), SearchSection.categories), ['Mercado']);
  });

  test('conta e cartão são achados pelo nome e levam ao destino certo', () {
    final results = build('nubank');

    final means = results.where((r) => r.section == SearchSection.means);
    expect(means.map((r) => r.title), ['Nubank', 'Nubank Platinum final 7772']);
    expect(means.first.subtitle, 'Ver lançamentos desta conta');
    expect(means.last.subtitle, 'Ver fatura e limite');
  });

  test(
    'lançamentos achados pelo repositório entram com data, onde e valor',
    () {
      final results = build('padaria', transactions: [padaria]);

      final result = results.singleWhere(
        (r) => r.section == SearchSection.transactions,
      );
      expect(result.title, 'Pães e frios');
      expect(result.subtitle, '20/11/2026 · Padaria Pão Quente');
      expect(result.amount, const Money.fromCents(-2500));
      expect(result.target, isA<OpenTransaction>());
    },
  );

  test('lançamento sem estabelecimento mostra o nome da conta no detalhe', () {
    final semEstabelecimento = Transaction(
      id: 'tx-pix',
      date: DateTime(2026, 12, 2),
      amount: const Money.fromCents(-7200),
      means: const AccountMeans('conta-nubank'),
      description: 'PIX ENVIADO',
    );

    final results = build('pix', transactions: [semEstabelecimento]);

    expect(
      results
          .singleWhere((r) => r.section == SearchSection.transactions)
          .subtitle,
      '02/12/2026 · Nubank',
    );
  });

  test(
    'os grupos vêm na ordem: telas, ações, categorias, contas, lançamentos',
    () {
      final results = build('a', transactions: [padaria]);

      final sections = results.map((result) => result.section).toList();
      expect(
        sections,
        orderedEquals(
          [...sections]..sort((a, b) => a.index.compareTo(b.index)),
        ),
      );
    },
  );

  test('texto sem nenhuma correspondência não devolve nada', () {
    expect(build('xyzzy'), isEmpty);
  });

  test('ação com atalho mostra a tecla dele', () {
    final results = build('novo lançamento');

    final action = results.firstWhere(
      (r) =>
          r.target is RunCommand &&
          (r.target as RunCommand).command == AppCommand.newTransaction,
    );
    expect(action.shortcutKey, 'N');
  });

  test('mostra no máximo $maxCategoryResults categorias', () {
    final many = [
      for (var i = 0; i < 20; i++)
        Category(id: 'c-$i', name: 'Categoria $i', group: obrigatorias),
    ];

    final results = buildSearchResults(
      query: 'categoria',
      categories: many,
      meansOptions: const [],
      transactions: const [],
    );

    expect(
      titlesIn(results, SearchSection.categories),
      hasLength(maxCategoryResults),
    );
  });
}
