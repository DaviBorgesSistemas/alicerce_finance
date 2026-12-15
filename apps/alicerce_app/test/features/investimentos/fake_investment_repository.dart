import 'dart:async';

import 'package:alicerce_core/alicerce_core.dart';

/// Carteira em memória para os testes de tela: guarda os ativos e o
/// histórico, e emite a lista nova a cada gravação, como os streams do
/// drift. Não lança nada no extrato (isso é do repositório de verdade).
final class FakeInvestmentRepository implements InvestmentRepository {
  FakeInvestmentRepository([List<Investment> initial = const []])
    : _investments = [...initial];

  final List<Investment> _investments;
  final _history = <InvestmentBalance>[];
  final _deleted = <String, Investment>{};
  final _changes = StreamController<void>.broadcast();
  var _nextId = 1;

  /// Faz a próxima leitura falhar (estado de erro da tela).
  bool shouldFail = false;

  /// Os movimentos recebidos, na ordem.
  final movements = <(String, InvestmentMovement)>[];

  List<Investment> get investments => List.unmodifiable(_investments);

  /// Põe pontos no histórico de saldos, como se já existissem.
  void seedHistory(Iterable<InvestmentBalance> points) {
    _history.addAll(points);
  }

  @override
  Stream<List<Investment>> watchAll() async* {
    if (shouldFail) throw StateError('disco indisponível');
    yield investments;
    await for (final _ in _changes.stream) {
      yield investments;
    }
  }

  @override
  Stream<List<InvestmentBalance>> watchBalanceHistory() async* {
    yield List.unmodifiable(_history);
    await for (final _ in _changes.stream) {
      yield List.unmodifiable(_history);
    }
  }

  @override
  Future<String> create(InvestmentDraft draft) async {
    if (!draft.isValid) throw ArgumentError(draft.problems().values.join());
    final id = 'ativo-${_nextId++}';
    _investments.add(_fromDraft(id, draft));
    _emit();
    return id;
  }

  @override
  Future<void> update(String id, InvestmentDraft draft) async {
    final index = _investments.indexWhere((item) => item.id == id);
    _investments[index] = _fromDraft(id, draft);
    _emit();
  }

  @override
  Future<void> changeGoal(String id, InvestmentGoal goal) async {
    final index = _investments.indexWhere((item) => item.id == id);
    _investments[index] = _fromDraft(
      id,
      _investments[index].toDraft().withGoal(goal),
    );
    _emit();
  }

  @override
  Future<void> registerMovement(String id, InvestmentMovement movement) async {
    final index = _investments.indexWhere((item) => item.id == id);
    final current = _investments[index];
    final problem = movement.problem(current.balance);
    if (problem != null) throw ArgumentError(problem);
    movements.add((id, movement));
    _investments[index] = _fromDraft(
      id,
      InvestmentDraft(
        accountId: current.accountId,
        product: current.product,
        assetClass: current.assetClass,
        category: current.category,
        liquidity: current.liquidity,
        goal: current.goal,
        balance: movement.balanceAfter(current.balance),
      ),
    );
    _emit();
  }

  @override
  Future<void> delete(String id) async {
    final index = _investments.indexWhere((item) => item.id == id);
    _deleted[id] = _investments.removeAt(index);
    _emit();
  }

  @override
  Future<void> restore(String id) async {
    _investments.add(_deleted.remove(id)!);
    _emit();
  }

  void _emit() => _changes.add(null);

  static Investment _fromDraft(String id, InvestmentDraft draft) => Investment(
    id: id,
    accountId: draft.accountId!,
    product: draft.product,
    assetClass: draft.assetClass,
    category: draft.category,
    liquidity: draft.liquidity,
    goal: draft.goal,
    balance: draft.balance,
    balanceUpdatedAt: DateTime(2026, 12, 15),
  );
}

extension on InvestmentDraft {
  InvestmentDraft withGoal(InvestmentGoal goal) => InvestmentDraft(
    accountId: accountId,
    product: product,
    assetClass: assetClass,
    category: category,
    liquidity: liquidity,
    goal: goal,
    balance: balance,
  );
}
