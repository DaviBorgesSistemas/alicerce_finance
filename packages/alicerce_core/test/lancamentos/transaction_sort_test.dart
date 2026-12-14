import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  final all = [
    transaction(
      'tx-1',
      cents: -45990,
      date: DateTime(2026, 12, 10),
      merchant: 'Supermercado',
      categoryId: mercado.id,
    ),
    transaction(
      'tx-2',
      cents: -12000,
      date: DateTime(2026, 12, 2),
      merchant: 'Água de coco',
      categoryId: alimentacao.id,
    ),
    transaction(
      'tx-3',
      cents: 850000,
      date: DateTime(2026, 12, 5),
      description: 'Salário',
    ),
  ];

  List<String> sortedIds(TransactionSort sort) => [
    for (final transaction in sort.apply(all, categoriesById)) transaction.id,
  ];

  test('por padrão, da data mais antiga para a mais nova', () {
    expect(sortedIds(const TransactionSort()), ['tx-2', 'tx-3', 'tx-1']);
  });

  test('clicar de novo na mesma coluna inverte a ordem', () {
    final descending = const TransactionSort().toggledBy(
      TransactionSortKey.date,
    );
    expect(descending.isAscending, isFalse);
    expect(sortedIds(descending), ['tx-1', 'tx-3', 'tx-2']);
  });

  test('clicar em outra coluna ordena por ela, crescente', () {
    final byAmount = const TransactionSort(
      isAscending: false,
    ).toggledBy(TransactionSortKey.amount);
    expect(byAmount.isAscending, isTrue);
    expect(sortedIds(byAmount), ['tx-1', 'tx-2', 'tx-3']);
  });

  test('estabelecimento ignora acentos e usa a descrição quando vazio', () {
    expect(sortedIds(const TransactionSort(key: TransactionSortKey.merchant)), [
      'tx-2',
      'tx-3',
      'tx-1',
    ]);
  });

  test('sem categoria fica por último', () {
    expect(sortedIds(const TransactionSort(key: TransactionSortKey.category)), [
      'tx-2',
      'tx-1',
      'tx-3',
    ]);
  });

  test('empate segue a ordem do cadastro', () {
    final sameDay = [
      transaction('tx-b', cents: -100, merchant: 'B'),
      transaction('tx-a', cents: -100, merchant: 'A'),
    ];
    final sorted = const TransactionSort(
      key: TransactionSortKey.amount,
    ).apply(sameDay, categoriesById);
    expect(sorted.map((transaction) => transaction.id), ['tx-a', 'tx-b']);
  });
}
