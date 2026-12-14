import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../sync/synced_writer.dart';

/// O que todo repositório faz com as linhas de uma tabela sincronizável da
/// família: filtrar pela família e pelas não excluídas, conferir se a linha
/// existe, excluir e desfazer a exclusão.
///
/// Toda tabela sincronizável tem `id`, `household_id` e `deleted_at`
/// (ADR 0006, ADR 0007); por isso as colunas são encontradas pelo nome.
final class HouseholdRows<T extends Table, D> {
  HouseholdRows({
    required AppDatabase database,
    required SyncedWriter writer,
    required TableInfo<T, D> table,
    required String householdId,
  }) : _database = database,
       _writer = writer,
       _table = table,
       _householdId = householdId;

  final AppDatabase _database;
  final SyncedWriter _writer;
  final TableInfo<T, D> _table;
  final String _householdId;

  GeneratedColumn<String> get _id => _column('id');
  GeneratedColumn<String> get _household => _column('household_id');
  GeneratedColumn<String> get _deletedAt => _column('deleted_at');

  /// Condição das linhas que aparecem nas telas: da família e não excluídas.
  Expression<bool> isVisible() =>
      _household.equals(_householdId) & _deletedAt.isNull();

  /// A linha [id] da família, sem as excluídas.
  /// Lança [StateError] se ela não existir.
  Future<D> findVisible(String id) => _findWhere(id, isVisible());

  /// Exclusão lógica da linha [id]. Lança [StateError] se ela não existir.
  Future<void> softDelete(String id) async {
    await findVisible(id);
    await _writer.softDelete(_table, id);
  }

  /// Desfaz a exclusão da linha [id]. Lança [StateError] se ela não for da
  /// família.
  Future<void> restore(String id) async {
    await _findWhere(id, _household.equals(_householdId));
    await _writer.update(
      _table,
      id,
      RawValuesInsertable<D>({'deleted_at': const Variable<String>(null)}),
    );
  }

  Future<D> _findWhere(String id, Expression<bool> condition) async {
    final row = await (_database.select(
      _table,
    )..where((_) => _id.equals(id) & condition)).getSingleOrNull();
    if (row == null) {
      throw StateError('${_table.actualTableName}: linha $id não existe');
    }
    return row;
  }

  GeneratedColumn<String> _column(String name) =>
      _table.columnsByName[name]! as GeneratedColumn<String>;
}
