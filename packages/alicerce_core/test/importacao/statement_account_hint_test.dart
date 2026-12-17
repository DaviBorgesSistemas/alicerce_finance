import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  const people = [
    Person(id: 'p-ana', name: 'Ana Souza', kind: PersonKind.holder),
    Person(id: 'p-davi', name: 'Davi', kind: PersonKind.holder),
  ];
  const nubankOfAna = StatementAccountHint(
    institution: 'Nubank',
    holderName: 'Ana',
  );

  Account account(String id, {String? owner, String? nickname}) => Account(
    id: id,
    institution: 'Nubank',
    nickname: nickname,
    ownerPersonId: owner,
    type: AccountType.checking,
    colorHex: '#820ad1',
    initials: 'NU',
    balance: Money.zero,
  );

  test('corrige a grafia do banco e recusa o que não é banco', () {
    expect(knownInstitutionName('Nubanck '), 'Nubank');
    expect(knownInstitutionName('Itaú'), 'Itaú');
    expect(knownInstitutionName('Amazon'), isNull);
  });

  test('acha o titular pelo primeiro nome', () {
    expect(nubankOfAna.findHolder(people)?.id, 'p-ana');
  });

  test('acha a conta cadastrada do mesmo banco e titular', () {
    final accounts = [
      account('a-davi', owner: 'p-davi'),
      account('a-ana', owner: 'p-ana'),
    ];
    expect(nubankOfAna.findAccount(accounts, people)?.id, 'a-ana');
  });

  test('com duas contas possíveis, não escolhe nenhuma', () {
    final accounts = [
      account('a-1', owner: 'p-ana'),
      account('a-2', owner: 'p-ana', nickname: 'Reserva'),
    ];
    expect(nubankOfAna.findAccount(accounts, people), isNull);
  });

  test('separa os lançamentos entre a conta citada e a padrão', () {
    StatementEntry entry(String description, {StatementAccountHint? hint}) =>
        StatementEntry(
          date: DateTime(2026, 11, 5),
          amount: const Money.fromCents(-1000),
          description: description,
          accountHint: hint,
        );
    final card = entry('Ana', hint: nubankOfAna);
    final market = entry('Mercado');

    expect(
      splitByAccount(
        [card, market],
        defaultMeans: const AccountMeans('a-davi'),
        meansByHint: {nubankOfAna: const AccountMeans('a-ana')},
      ),
      {
        const AccountMeans('a-ana'): [card],
        const AccountMeans('a-davi'): [market],
      },
    );
  });
}
