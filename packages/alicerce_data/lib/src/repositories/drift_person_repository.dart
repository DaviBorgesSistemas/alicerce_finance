import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../sync/synced_writer.dart';
import 'household_rows.dart';

/// [PersonRepository] sobre a tabela `people`.
final class DriftPersonRepository implements PersonRepository {
  DriftPersonRepository({
    required AppDatabase database,
    required SyncedWriter writer,
    required String householdId,
    IdGenerator ids = const UuidV7Generator(),
    DateTime Function() now = DateTime.now,
  }) : _database = database,
       _writer = writer,
       _householdId = householdId,
       _ids = ids,
       _now = now,
       _rows = HouseholdRows(
         database: database,
         writer: writer,
         table: database.people,
         householdId: householdId,
       );

  final AppDatabase _database;
  final SyncedWriter _writer;
  final String _householdId;
  final IdGenerator _ids;
  final DateTime Function() _now;
  final HouseholdRows<People, PersonRow> _rows;

  /// Onde uma pessoa pode aparecer. Cada item é o nome para a tela, a tabela,
  /// a coluna que aponta para `people` e uma condição extra (só linhas que
  /// ainda "valem"). Nomes de tabela e coluna são fixos, nunca vêm do
  /// usuário.
  static const _usages = [
    (label: 'contas', table: 'accounts', column: 'owner_person_id', extra: ''),
    (label: 'cartões', table: 'cards', column: 'owner_person_id', extra: ''),
    (
      label: 'lançamentos',
      table: 'transactions',
      column: 'person_id',
      extra: '',
    ),
    (label: 'bens', table: 'assets', column: 'owner_person_id', extra: ''),
    (
      label: 'apólices',
      table: 'insurance_policies',
      column: 'person_id',
      extra: '',
    ),
    (
      label: 'o simulador de aposentadoria',
      table: 'retirement_plans',
      column: 'reference_person_id',
      extra: '',
    ),
    // A linha de necessidades existe depois que a família abre a
    // configuração; zerada, não prende a pessoa.
    (
      label: 'necessidades de proteção',
      table: 'protection_needs',
      column: 'person_id',
      extra:
          'AND (education_cents > 0 OR lifestyle_monthly_cents > 0 '
          'OR succession_cents > 0)',
    ),
  ];

  @override
  Stream<List<Person>> watchAll() {
    final query = _database.select(_database.people)
      ..where((_) => _rows.isVisible())
      ..orderBy([(person) => OrderingTerm(expression: person.sortOrder)]);
    return query.watch().map(
      (rows) => [for (final row in rows) _toPerson(row)],
    );
  }

  @override
  Future<String> create(PersonDraft draft) {
    return _database.transaction(() async {
      final people = await _loadPeople();
      _checkIsValid(draft, others: people);
      final id = _ids.newId();
      await _writer.insert(
        _database.people,
        PeopleCompanion.insert(
          id: id,
          householdId: _householdId,
          name: draft.name,
          kind: Value(_storedKind(draft.kind)),
          birthDate: Value(_storedBirthDate(draft.birthDate)),
          sortOrder: Value(await _nextSortOrder()),
          // Os instantes são preenchidos pelo SyncedWriter.
          createdAt: '',
          updatedAt: '',
        ),
      );
      return id;
    });
  }

  @override
  Future<void> update(String id, PersonDraft draft) {
    return _database.transaction(() async {
      await _rows.findVisible(id);
      final others = [
        for (final person in await _loadPeople())
          if (person.id != id) person,
      ];
      _checkIsValid(draft, others: others);
      await _writer.update(
        _database.people,
        id,
        PeopleCompanion(
          name: Value(draft.name),
          birthDate: Value(_storedBirthDate(draft.birthDate)),
        ),
      );
    });
  }

  @override
  Future<void> delete(String id) {
    return _database.transaction(() async {
      final row = await _rows.findVisible(id);
      if (row.kind == _holderKind && await _countOtherHolders(id) == 0) {
        throw const LastHolderCannotBeRemoved();
      }
      final usedIn = await _findUsages(id);
      if (usedIn.isNotEmpty) throw PersonInUse(usedIn);
      await _rows.softDelete(id);
    });
  }

  @override
  Future<void> restore(String id) => _rows.restore(id);

  @override
  Future<void> setBirthDate(String personId, DateTime? birthDate) {
    if (birthDate != null) {
      final problem = Person.birthDateProblem(birthDate, _now());
      if (problem != null) throw ArgumentError(problem);
    }
    return _database.transaction(() async {
      await _rows.findVisible(personId);
      await _writer.update(
        _database.people,
        personId,
        PeopleCompanion(birthDate: Value(_storedBirthDate(birthDate))),
      );
    });
  }

  static const _holderKind = 'titular';

  void _checkIsValid(PersonDraft draft, {required List<Person> others}) {
    final problems = draft.problems(others: others, today: _now());
    if (problems.isNotEmpty) throw ArgumentError(problems.values.join(' '));
  }

  Future<List<Person>> _loadPeople() => watchAll().first;

  Future<int> _nextSortOrder() async {
    final highest = _database.people.sortOrder.max();
    final row =
        await (_database.selectOnly(_database.people)
              ..addColumns([highest])
              ..where(_rows.isVisible()))
            .getSingle();
    return (row.read(highest) ?? -1) + 1;
  }

  Future<int> _countOtherHolders(String id) async {
    final count = _database.people.id.count();
    final row =
        await (_database.selectOnly(_database.people)
              ..addColumns([count])
              ..where(
                _rows.isVisible() &
                    _database.people.kind.equals(_holderKind) &
                    _database.people.id.equals(id).not(),
              ))
            .getSingle();
    return row.read(count) ?? 0;
  }

  /// Os nomes (em português) de onde a pessoa ainda aparece.
  Future<List<String>> _findUsages(String id) async {
    final usedIn = <String>[];
    for (final usage in _usages) {
      final rows = await _database
          .customSelect(
            'SELECT 1 FROM ${usage.table} '
            'WHERE household_id = ?1 AND ${usage.column} = ?2 '
            'AND deleted_at IS NULL ${usage.extra} LIMIT 1',
            variables: [Variable(_householdId), Variable(id)],
          )
          .get();
      if (rows.isNotEmpty) usedIn.add(usage.label);
    }
    return usedIn;
  }

  static String _storedKind(PersonKind kind) =>
      kind == PersonKind.holder ? _holderKind : 'dependente';

  static String? _storedBirthDate(DateTime? birthDate) =>
      birthDate == null ? null : toStoredDate(birthDate);

  static Person _toPerson(PersonRow row) => Person(
    id: row.id,
    name: row.name,
    kind: row.kind == 'dependente' ? PersonKind.dependent : PersonKind.holder,
    birthDate: row.birthDate == null ? null : parseStoredDate(row.birthDate!),
  );
}
