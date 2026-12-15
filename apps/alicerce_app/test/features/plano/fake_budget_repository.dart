import 'dart:async';

import 'package:alicerce_core/alicerce_core.dart';

/// Plano em memória: as gravações aparecem na hora para quem observa.
final class FakeBudgetRepository implements BudgetRepository {
  FakeBudgetRepository({
    List<BudgetEntry> entries = const [],
    this.spending = const {},
    this.failsToLoad = false,
  }) : _entries = [...entries];

  final List<BudgetEntry> _entries;
  final Map<String, Money> spending;
  final bool failsToLoad;
  final _changes = StreamController<void>.broadcast();

  /// O que cada gravação recebeu, na ordem.
  final saved = <({Month month, List<CategoryBudgetDraft> drafts})>[];

  /// Períodos de gasto pedidos pela tela.
  final requestedSpending = <({Month from, Month to})>[];

  @override
  Stream<List<BudgetEntry>> watchEntries() async* {
    if (failsToLoad) throw StateError('banco indisponível');
    yield [..._entries];
    await for (final _ in _changes.stream) {
      yield [..._entries];
    }
  }

  @override
  Stream<Map<String, Money>> watchSpending({
    required Month from,
    required Month to,
  }) {
    requestedSpending.add((from: from, to: to));
    return Stream.value(spending);
  }

  @override
  Future<void> save(Month month, Iterable<CategoryBudgetDraft> drafts) async {
    final list = drafts.toList();
    saved.add((month: month, drafts: list));
    for (final draft in list) {
      _entries
        ..removeWhere(
          (entry) =>
              entry.categoryId == draft.categoryId &&
              entry.effectiveMonth == month,
        )
        ..add(
          BudgetEntry(
            categoryId: draft.categoryId,
            effectiveMonth: month,
            values: draft.values,
          ),
        );
    }
    _changes.add(null);
  }
}
