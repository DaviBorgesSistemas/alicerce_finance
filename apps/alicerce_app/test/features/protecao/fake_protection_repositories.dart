import 'dart:async';

import 'package:alicerce_core/alicerce_core.dart';

/// Apólices em memória para os testes de tela: emite a lista nova a cada
/// gravação, como os streams do drift.
final class FakeInsurancePolicyRepository implements InsurancePolicyRepository {
  FakeInsurancePolicyRepository([List<InsurancePolicy> initial = const []])
    : _items = [...initial];

  final List<InsurancePolicy> _items;
  final _deleted = <String, InsurancePolicy>{};
  final _changes = StreamController<void>.broadcast();
  var _nextId = 1;

  /// Faz a próxima leitura falhar (estado de erro da tela).
  bool shouldFail = false;

  List<InsurancePolicy> get policies => List.unmodifiable(_items);

  @override
  Stream<List<InsurancePolicy>> watchAll() async* {
    if (shouldFail) throw StateError('disco indisponível');
    yield policies;
    await for (final _ in _changes.stream) {
      yield policies;
    }
  }

  @override
  Future<String> create(InsurancePolicyDraft draft) async {
    if (!draft.isValid) throw ArgumentError(draft.problems().values.join());
    final id = 'apolice-${_nextId++}';
    _items.add(_from(id, draft));
    _changes.add(null);
    return id;
  }

  @override
  Future<void> update(String id, InsurancePolicyDraft draft) async {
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

  static InsurancePolicy _from(String id, InsurancePolicyDraft draft) =>
      InsurancePolicy(
        id: id,
        insurer: draft.insurer,
        type: draft.type,
        coverage: draft.coverage,
        premium: draft.premium,
        insuredPersonId: draft.insuredPersonId,
        renewalDate: draft.renewalDate,
      );
}

/// Necessidades de cobertura em memória para os testes de tela.
final class FakeProtectionNeedRepository implements ProtectionNeedRepository {
  FakeProtectionNeedRepository([List<ProtectionNeed> initial = const []])
    : _items = [...initial];

  final List<ProtectionNeed> _items;
  final _changes = StreamController<void>.broadcast();

  List<ProtectionNeed> get needs => List.unmodifiable(_items);

  @override
  Stream<List<ProtectionNeed>> watchAll() async* {
    yield needs;
    await for (final _ in _changes.stream) {
      yield needs;
    }
  }

  @override
  Future<void> save(ProtectionNeed need) async {
    if (need.problems().isNotEmpty) {
      throw ArgumentError(need.problems().values.join());
    }
    _items.removeWhere((item) => item.personId == need.personId);
    _items.add(need);
    _changes.add(null);
  }
}
