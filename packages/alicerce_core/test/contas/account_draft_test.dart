import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  test('sem sigla, usa as duas primeiras letras da instituição', () {
    final draft = AccountDraft(institution: ' Nubank ', colorHex: '#8a05be');

    expect(draft.institution, 'Nubank');
    expect(draft.initials, 'NU');
  });

  test('sigla informada vai em maiúsculas e com até 3 letras', () {
    final draft = AccountDraft(
      institution: 'Banco Inter',
      colorHex: '#ff7a00',
      initials: 'inter',
    );

    expect(draft.initials, 'INT');
  });

  test('apelido em branco vira nenhum apelido', () {
    final draft = AccountDraft(
      institution: 'Itaú',
      colorHex: '#ec7000',
      nickname: '   ',
    );

    expect(draft.nickname, isNull);
  });

  test('instituição e cor são obrigatórias', () {
    final draft = AccountDraft(institution: ' ', colorHex: 'azul');

    expect(draft.problems().keys, [
      AccountField.institution,
      AccountField.color,
    ]);
    expect(draft.isValid, isFalse);
  });

  group('saldo desatualizado', () {
    Account account(DateTime? balanceUpdatedAt) => Account(
      id: 'a1',
      institution: 'Nubank',
      type: AccountType.checking,
      colorHex: '#8a05be',
      initials: 'NU',
      balance: const Money.fromCents(523450),
      balanceUpdatedAt: balanceUpdatedAt,
    );
    final now = DateTime.utc(2026, 12, 13);

    test('atualizado há 30 dias ainda vale', () {
      expect(account(DateTime.utc(2026, 11, 13)).isBalanceStale(now), isFalse);
    });

    test('atualizado há mais de 30 dias está desatualizado', () {
      expect(account(DateTime.utc(2026, 11, 12)).isBalanceStale(now), isTrue);
    });

    test('nunca atualizado está desatualizado', () {
      expect(account(null).isBalanceStale(now), isTrue);
    });
  });

  test('nome de exibição inclui o apelido, se houver', () {
    final draft = AccountDraft(
      institution: 'Nubank',
      nickname: 'Reserva',
      colorHex: '#8a05be',
    );
    final account = Account(
      id: 'a1',
      institution: draft.institution,
      nickname: draft.nickname,
      type: draft.type,
      colorHex: draft.colorHex,
      initials: draft.initials,
      balance: draft.balance,
    );

    expect(account.displayName, 'Nubank · Reserva');
  });
}
