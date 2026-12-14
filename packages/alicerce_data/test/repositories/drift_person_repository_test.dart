import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  test('lista titulares e dependentes na ordem do cadastro', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final householdId = await createFamily(
      database: database,
      writer: await SyncedWriter.open(database),
      ids: const UuidV7Generator(),
      draft: FamilyDraft(
        householdName: 'Ana, Davi e Elisa',
        holders: ['Ana', 'Davi'],
        dependents: ['Elisa'],
      ),
    );

    final people = await DriftPersonRepository(
      database: database,
      householdId: householdId,
    ).watchAll().first;

    expect(
      [for (final person in people) person.name],
      ['Ana', 'Davi', 'Elisa'],
    );
    expect([for (final person in people) person.isHolder], [true, true, false]);
  });
}
