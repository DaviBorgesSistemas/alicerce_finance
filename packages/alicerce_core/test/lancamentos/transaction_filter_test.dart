import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  final supermercado = transaction(
    'tx-1',
    cents: -45990,
    merchant: 'Supermercado Boa Compra',
    categoryId: mercado.id,
  );
  final restaurante = transaction(
    'tx-2',
    cents: -12000,
    description: 'Almoço de domingo',
    categoryId: alimentacao.id,
    means: platinum,
    tags: ['Férias'],
  );
  final salarioDezembro = transaction(
    'tx-3',
    cents: 850000,
    description: 'Salário',
    categoryId: salario.id,
  );
  final semCategoria = transaction('tx-4', cents: -2500, merchant: 'Padaria');
  final all = [supermercado, restaurante, salarioDezembro, semCategoria];

  List<String> idsMatching(TransactionFilter filter) => [
    for (final transaction in filter.apply(all, categoriesById)) transaction.id,
  ];

  test('sem filtro, passa tudo', () {
    expect(TransactionFilter.none.isActive, isFalse);
    expect(idsMatching(TransactionFilter.none), hasLength(4));
  });

  test('a busca ignora maiúsculas e acentos', () {
    expect(idsMatching(const TransactionFilter(text: 'ALMOCO')), ['tx-2']);
    expect(idsMatching(const TransactionFilter(text: 'boa compra')), ['tx-1']);
  });

  test('a busca acha pela tag e pelo nome da categoria', () {
    expect(idsMatching(const TransactionFilter(text: 'ferias')), ['tx-2']);
    expect(idsMatching(const TransactionFilter(text: 'mercado')), ['tx-1']);
  });

  test('filtra pela classificação e pela categoria', () {
    expect(idsMatching(TransactionFilter(groupId: obrigatorias.id)), [
      'tx-1',
      'tx-2',
    ]);
    expect(idsMatching(TransactionFilter(categoryId: salario.id)), ['tx-3']);
  });

  test('filtra pela conta ou cartão', () {
    expect(idsMatching(TransactionFilter(meansId: platinum.id)), ['tx-2']);
  });

  test('só entradas ou só saídas', () {
    expect(
      idsMatching(
        const TransactionFilter(direction: TransactionDirection.income),
      ),
      ['tx-3'],
    );
    expect(
      idsMatching(
        const TransactionFilter(direction: TransactionDirection.expense),
      ),
      ['tx-1', 'tx-2', 'tx-4'],
    );
  });

  test('só sem categoria', () {
    expect(idsMatching(const TransactionFilter(onlyUncategorized: true)), [
      'tx-4',
    ]);
  });

  test('os filtros valem juntos', () {
    final filter = TransactionFilter(
      groupId: obrigatorias.id,
      meansId: nubank.id,
    );
    expect(idsMatching(filter), ['tx-1']);
  });

  test('copyWith limpa um campo com uma função que devolve null', () {
    final filter = TransactionFilter(groupId: obrigatorias.id, text: 'pão');

    final cleared = filter.copyWith(groupId: () => null);

    expect(cleared.groupId, isNull);
    expect(cleared.text, 'pão');
    expect(cleared.isActive, isTrue);
  });
}
