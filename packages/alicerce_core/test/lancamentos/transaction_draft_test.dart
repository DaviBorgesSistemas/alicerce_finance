import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  TransactionDraft draft({
    TransactionDirection direction = TransactionDirection.expense,
    Money? amount = const Money.fromCents(45990),
    DateTime? date,
    PaymentMeans? means = nubank,
    String merchant = 'Supermercado',
    String description = '',
    List<String> tags = const [],
    int installmentCount = 1,
  }) => TransactionDraft(
    direction: direction,
    amount: amount,
    date: date ?? DateTime(2026, 12, 13),
    means: means,
    merchant: merchant,
    description: description,
    tags: tags,
    installmentCount: installmentCount,
  );

  test('saída fica negativa e entrada positiva', () {
    expect(draft().signedAmount, const Money.fromCents(-45990));
    expect(
      draft(direction: TransactionDirection.income).signedAmount,
      const Money.fromCents(45990),
    );
  });

  test('a data perde a hora', () {
    expect(
      draft(date: DateTime(2026, 12, 13, 18, 30)).date,
      DateTime(2026, 12, 13),
    );
  });

  test('valor, data, conta e texto são obrigatórios', () {
    final problems = TransactionDraft(
      direction: TransactionDirection.expense,
      amount: Money.zero,
      date: null,
      means: null,
    ).problems();

    expect(problems.keys, {
      TransactionField.amount,
      TransactionField.date,
      TransactionField.means,
      TransactionField.text,
    });
    expect(problems[TransactionField.text], contains('estabelecimento'));
  });

  test('basta o estabelecimento ou a descrição', () {
    expect(draft(merchant: '', description: 'Compra do mês').isValid, isTrue);
    expect(draft(merchant: '  ', description: ' ').isValid, isFalse);
  });

  test('só compras no cartão são parceladas', () {
    expect(draft(means: platinum, installmentCount: 10).isValid, isTrue);
    expect(
      draft(installmentCount: 3).problems()[TransactionField.installments],
      'Só compras no cartão são parceladas.',
    );
    expect(
      draft(
        means: platinum,
        direction: TransactionDirection.income,
        installmentCount: 3,
      ).isValid,
      isFalse,
    );
  });

  test('parcelas entre 1 e 48', () {
    expect(draft(means: platinum, installmentCount: 0).isValid, isFalse);
    expect(draft(means: platinum, installmentCount: 48).isValid, isTrue);
    expect(draft(means: platinum, installmentCount: 49).isValid, isFalse);
  });

  test('tags sem espaços, sem vazias, sem repetir e em ordem', () {
    expect(draft(tags: [' Férias ', 'reembolso', 'ferias', '', '13º']).tags, [
      '13º',
      'Férias',
      'reembolso',
    ]);
  });

  test('observação em branco vira nula', () {
    final withBlankNotes = TransactionDraft(
      direction: TransactionDirection.expense,
      amount: const Money.fromCents(100),
      date: DateTime(2026, 12, 13),
      means: nubank,
      merchant: 'Padaria',
      notes: '   ',
    );
    expect(withBlankNotes.notes, isNull);
  });

  test('editar um lançamento devolve os mesmos dados', () {
    final original = transaction(
      'tx-1',
      cents: -45990,
      merchant: 'Supermercado',
      categoryId: mercado.id,
      tags: ['Casa'],
    );

    final reopened = original.toDraft();

    expect(reopened.direction, TransactionDirection.expense);
    expect(reopened.amount, const Money.fromCents(45990));
    expect(reopened.signedAmount, original.amount);
    expect(reopened.categoryId, mercado.id);
    expect(reopened.tags, ['Casa']);
    expect(reopened.installmentCount, 1);
  });

  test('withDate muda só a data', () {
    final moved = draft(tags: ['Casa']).withDate(DateTime(2027, 1, 2));

    expect(moved.date, DateTime(2027, 1, 2));
    expect(moved.merchant, 'Supermercado');
    expect(moved.tags, ['Casa']);
    expect(moved.signedAmount, const Money.fromCents(-45990));
  });
}
