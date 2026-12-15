import 'dart:async';

import 'package:alicerce_core/alicerce_core.dart';

/// Bens em memória para os testes de tela: emite a lista nova a cada
/// gravação, como os streams do drift.
final class FakePossessionRepository implements PossessionRepository {
  FakePossessionRepository([List<Possession> initial = const []])
    : _items = [...initial];

  final List<Possession> _items;
  final _deleted = <String, Possession>{};
  final _changes = StreamController<void>.broadcast();
  var _nextId = 1;

  /// Faz a próxima leitura falhar (estado de erro da tela).
  bool shouldFail = false;

  List<Possession> get possessions => List.unmodifiable(_items);

  @override
  Stream<List<Possession>> watchAll() async* {
    if (shouldFail) throw StateError('disco indisponível');
    yield possessions;
    await for (final _ in _changes.stream) {
      yield possessions;
    }
  }

  @override
  Future<String> create(PossessionDraft draft) async {
    if (!draft.isValid) throw ArgumentError(draft.problems().values.join());
    final id = 'bem-${_nextId++}';
    _items.add(_from(id, draft));
    _changes.add(null);
    return id;
  }

  @override
  Future<void> update(String id, PossessionDraft draft) async {
    final index = _items.indexWhere((item) => item.id == id);
    _items[index] = _from(id, draft);
    _changes.add(null);
  }

  @override
  Future<void> delete(String id) async {
    final index = _items.indexWhere((item) => item.id == id);
    _deleted[id] = _items.removeAt(index);
    _changes.add(null);
  }

  @override
  Future<void> restore(String id) async {
    _items.add(_deleted.remove(id)!);
    _changes.add(null);
  }

  static Possession _from(String id, PossessionDraft draft) => Possession(
    id: id,
    type: draft.type,
    name: draft.name,
    value: draft.value,
    ownerPersonId: draft.ownerPersonId,
  );
}

/// Financiamentos e dívidas em memória para os testes de tela.
final class FakeDebtRepository implements DebtRepository {
  FakeDebtRepository([List<Debt> initial = const []]) : _items = [...initial];

  final List<Debt> _items;
  final _deleted = <String, Debt>{};
  final _changes = StreamController<void>.broadcast();
  var _nextId = 1;

  bool shouldFail = false;

  List<Debt> get debts => List.unmodifiable(_items);

  @override
  Stream<List<Debt>> watchAll() async* {
    if (shouldFail) throw StateError('disco indisponível');
    yield debts;
    await for (final _ in _changes.stream) {
      yield debts;
    }
  }

  @override
  Future<String> create(DebtDraft draft) async {
    if (!draft.isValid) throw ArgumentError(draft.problems().values.join());
    final id = 'divida-${_nextId++}';
    _items.add(_from(id, draft));
    _changes.add(null);
    return id;
  }

  @override
  Future<void> update(String id, DebtDraft draft) async {
    final index = _items.indexWhere((item) => item.id == id);
    _items[index] = _from(id, draft);
    _changes.add(null);
  }

  @override
  Future<void> delete(String id) async {
    final index = _items.indexWhere((item) => item.id == id);
    _deleted[id] = _items.removeAt(index);
    _changes.add(null);
  }

  @override
  Future<void> restore(String id) async {
    _items.add(_deleted.remove(id)!);
    _changes.add(null);
  }

  static Debt _from(String id, DebtDraft draft) => Debt(
    id: id,
    type: draft.type,
    name: draft.name,
    institution: draft.institution,
    balance: draft.balance,
    installment: draft.installment,
    remainingInstallments: draft.remainingInstallments,
    dueDay: draft.dueDay,
  );
}

/// Fotografias do patrimônio em memória; [recorded] guarda cada gravação
/// recebida, na ordem, para os testes conferirem.
final class FakeNetWorthSnapshotRepository
    implements NetWorthSnapshotRepository {
  FakeNetWorthSnapshotRepository([List<NetWorthSnapshot> initial = const []])
    : _snapshots = [...initial];

  final List<NetWorthSnapshot> _snapshots;
  final _changes = StreamController<void>.broadcast();

  /// As gravações recebidas por [record], na ordem.
  final recorded = <NetWorthSnapshot>[];

  @override
  Stream<List<NetWorthSnapshot>> watchAll() async* {
    yield _sorted();
    await for (final _ in _changes.stream) {
      yield _sorted();
    }
  }

  @override
  Future<void> record(NetWorthSnapshot snapshot) async {
    recorded.add(snapshot);
    _snapshots
      ..removeWhere((item) => item.month == snapshot.month)
      ..add(snapshot);
    _changes.add(null);
  }

  List<NetWorthSnapshot> _sorted() =>
      [..._snapshots]..sort((a, b) => a.month.compareTo(b.month));
}
