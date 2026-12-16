import 'dart:async';

import 'package:alicerce_core/alicerce_core.dart';

/// Repositórios em memória para os testes de tela: guardam as linhas numa
/// lista e emitem a lista nova a cada gravação, como os streams do drift.

final class FakePersonRepository implements PersonRepository {
  FakePersonRepository(List<Person> initial) : people = [...initial];

  final List<Person> people;
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<List<Person>> watchAll() async* {
    yield List.unmodifiable(people);
    await for (final _ in _changes.stream) {
      yield List.unmodifiable(people);
    }
  }

  /// Pessoas que [delete] recusa, com o motivo (como o banco faria).
  final blockedRemovals = <String, PersonRemovalBlocked>{};

  /// Os ids removidos (e ainda não restaurados), na ordem.
  final deletedIds = <String>[];

  var _nextId = 1;

  @override
  Future<String> create(PersonDraft draft) async {
    final id = 'novo-${_nextId++}';
    people.add(
      Person(
        id: id,
        name: draft.name,
        kind: draft.kind,
        birthDate: draft.birthDate,
      ),
    );
    _changes.add(null);
    return id;
  }

  @override
  Future<void> update(String id, PersonDraft draft) async {
    final index = people.indexWhere((person) => person.id == id);
    people[index] = Person(
      id: id,
      name: draft.name,
      kind: people[index].kind,
      birthDate: draft.birthDate,
    );
    _changes.add(null);
  }

  final _removed = <String, Person>{};

  @override
  Future<void> delete(String id) async {
    final blocked = blockedRemovals[id];
    if (blocked != null) throw blocked;
    _removed[id] = people.firstWhere((person) => person.id == id);
    people.removeWhere((person) => person.id == id);
    deletedIds.add(id);
    _changes.add(null);
  }

  @override
  Future<void> restore(String id) async {
    people.add(_removed.remove(id)!);
    deletedIds.remove(id);
    _changes.add(null);
  }

  @override
  Future<void> setBirthDate(String personId, DateTime? birthDate) async {
    final index = people.indexWhere((person) => person.id == personId);
    final person = people[index];
    people[index] = Person(
      id: person.id,
      name: person.name,
      kind: person.kind,
      birthDate: birthDate,
    );
    _changes.add(null);
  }
}

final class FakeAccountRepository implements AccountRepository {
  FakeAccountRepository([List<Account> initial = const []])
    : _accounts = [...initial];

  final List<Account> _accounts;
  final _deleted = <String, Account>{};
  final _changes = StreamController<List<Account>>.broadcast();
  var _nextId = 1;

  /// Faz a próxima leitura falhar (estado de erro da tela).
  bool shouldFail = false;

  List<Account> get accounts => List.unmodifiable(_accounts);

  @override
  Stream<List<Account>> watchAll() async* {
    if (shouldFail) throw StateError('disco indisponível');
    yield accounts;
    yield* _changes.stream;
  }

  @override
  Future<String> create(AccountDraft draft) async {
    if (!draft.isValid) throw ArgumentError(draft.problems().values.join());
    final id = 'conta-${_nextId++}';
    _accounts.add(_fromDraft(id, draft));
    _emit();
    return id;
  }

  @override
  Future<void> update(String id, AccountDraft draft) async {
    final index = _accounts.indexWhere((account) => account.id == id);
    _accounts[index] = _fromDraft(id, draft);
    _emit();
  }

  @override
  Future<void> updateBalance(String id, Money balance) async {
    final index = _accounts.indexWhere((account) => account.id == id);
    final current = _accounts[index];
    _accounts[index] = _fromDraft(
      id,
      AccountDraft(
        institution: current.institution,
        colorHex: current.colorHex,
        initials: current.initials,
        balance: balance,
      ),
    );
    _emit();
  }

  @override
  Future<void> delete(String id) async {
    final index = _accounts.indexWhere((account) => account.id == id);
    _deleted[id] = _accounts.removeAt(index);
    _emit();
  }

  @override
  Future<void> restore(String id) async {
    _accounts.add(_deleted.remove(id)!);
    _emit();
  }

  void _emit() => _changes.add(accounts);

  static Account _fromDraft(String id, AccountDraft draft) => Account(
    id: id,
    institution: draft.institution,
    nickname: draft.nickname,
    ownerPersonId: draft.ownerPersonId,
    type: draft.type,
    colorHex: draft.colorHex,
    initials: draft.initials,
    balance: draft.balance,
    balanceUpdatedAt: DateTime(2026, 12, 13),
  );
}

final class FakeCreditCardRepository implements CreditCardRepository {
  FakeCreditCardRepository([List<CreditCard> initial = const []])
    : _cards = [...initial];

  final List<CreditCard> _cards;
  final _changes = StreamController<List<CreditCard>>.broadcast();
  var _nextId = 1;

  List<CreditCard> get cards => List.unmodifiable(_cards);

  @override
  Stream<List<CreditCard>> watchAll() async* {
    yield cards;
    yield* _changes.stream;
  }

  @override
  Future<String> create(CreditCardDraft draft) async {
    if (!draft.isValid) throw ArgumentError(draft.problems().values.join());
    final id = 'cartao-${_nextId++}';
    _cards.add(
      CreditCard(
        id: id,
        name: draft.name,
        lastFourDigits: draft.lastFourDigits,
        limit: draft.limit,
        billingDays: draft.billingDays,
        colorHex: draft.colorHex,
        ownerPersonId: draft.ownerPersonId,
        paymentAccountId: draft.paymentAccountId,
        variant: draft.variant,
      ),
    );
    _changes.add(cards);
    return id;
  }

  @override
  Future<void> update(String id, CreditCardDraft draft) async {}

  @override
  Future<void> delete(String id) async {
    _cards.removeWhere((card) => card.id == id);
    _changes.add(cards);
  }

  @override
  Future<void> restore(String id) async {}
}

final class FakeCardStatementRepository implements CardStatementRepository {
  FakeCardStatementRepository({
    this.totals = const [],
    this.statementLines = const {},
  });

  final List<StatementTotals> totals;

  /// Compras e pagamentos de cada fatura, por cartão e mês.
  final Map<(String, Month), List<Transaction>> statementLines;

  /// Os pagamentos pedidos pela tela, na ordem.
  final payments = <StatementPaymentDraft>[];

  @override
  Stream<List<StatementTotals>> watchTotals() => Stream.value(totals);

  @override
  Stream<List<Transaction>> watchStatement(String cardId, Month month) =>
      Stream.value(statementLines[(cardId, month)] ?? const []);

  @override
  Future<String> pay(StatementPaymentDraft draft) async {
    payments.add(draft);
    return 'pagamento-${payments.length}';
  }
}
