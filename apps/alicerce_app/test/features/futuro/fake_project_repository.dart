import 'dart:async';

import 'package:alicerce_core/alicerce_core.dart';

/// Projetos em memória para os testes de tela: emite a lista nova a cada
/// gravação, como os streams do drift.
final class FakeProjectRepository implements ProjectRepository {
  FakeProjectRepository([List<Project> initial = const []])
    : _items = [...initial];

  final List<Project> _items;
  final _deleted = <String, Project>{};
  final _changes = StreamController<void>.broadcast();
  var _nextId = 1;

  /// Faz a próxima leitura falhar (estado de erro da tela).
  bool shouldFail = false;

  List<Project> get projects => List.unmodifiable(_items);

  @override
  Stream<List<Project>> watchAll() async* {
    if (shouldFail) throw StateError('disco indisponível');
    yield projects;
    await for (final _ in _changes.stream) {
      yield projects;
    }
  }

  @override
  Future<String> create(ProjectDraft draft) async {
    if (!draft.isValid) throw ArgumentError(draft.problems().values.join());
    final id = 'projeto-${_nextId++}';
    _items.add(_from(id, draft));
    _changes.add(null);
    return id;
  }

  @override
  Future<void> update(String id, ProjectDraft draft) async {
    final index = _items.indexWhere((item) => item.id == id);
    _items[index] = _from(id, draft);
    _changes.add(null);
  }

  @override
  Future<void> setActive(String id, {required bool isActive}) async {
    final index = _items.indexWhere((item) => item.id == id);
    final draft = _items[index].toDraft();
    _items[index] = _from(
      id,
      ProjectDraft(
        name: draft.name,
        categoryId: draft.categoryId,
        targetDate: draft.targetDate,
        priority: draft.priority,
        target: draft.target,
        allocated: draft.allocated,
        isActive: isActive,
      ),
    );
    _changes.add(null);
  }

  @override
  Future<void> setPriorityActive(
    ProjectPriority priority, {
    required bool isActive,
  }) async {
    for (final project in [..._items]) {
      if (project.priority == priority) {
        await setActive(project.id, isActive: isActive);
      }
    }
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

  static Project _from(String id, ProjectDraft draft) => Project(
    id: id,
    name: draft.name,
    categoryId: draft.categoryId,
    targetDate: draft.targetDate,
    priority: draft.priority,
    target: draft.target,
    allocated: draft.allocated,
    isActive: draft.isActive,
  );
}
