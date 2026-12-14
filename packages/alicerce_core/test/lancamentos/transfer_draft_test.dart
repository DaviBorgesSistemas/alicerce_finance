import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  TransferDraft transfer({
    String? from = 'conta-nubank',
    String? to = 'conta-inter',
    Money? amount = const Money.fromCents(150000),
    String description = '',
  }) => TransferDraft(
    fromAccountId: from,
    toAccountId: to,
    amount: amount,
    date: DateTime(2026, 12, 13),
    description: description,
  );

  test('transferência entre duas contas é válida', () {
    expect(transfer().isValid, isTrue);
  });

  test('sem descrição, usa "Transferência"', () {
    expect(transfer().description, 'Transferência');
    expect(transfer(description: ' Reserva ').description, 'Reserva');
  });

  test('origem e destino precisam ser contas diferentes', () {
    expect(
      transfer(to: 'conta-nubank').problems()[TransferField.to],
      'Escolha uma conta diferente da de origem.',
    );
  });

  test('contas e valor são obrigatórios', () {
    expect(transfer(from: null, to: null, amount: Money.zero).problems().keys, {
      TransferField.from,
      TransferField.to,
      TransferField.amount,
    });
  });
}
