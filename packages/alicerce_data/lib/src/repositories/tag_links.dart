import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../sync/synced_writer.dart';

/// Tags dos lançamentos: a tabela `tags` guarda cada nome uma vez por
/// família, e `transaction_tags` liga o lançamento à tag.
///
/// O nome da tag não diferencia maiúsculas (`COLLATE NOCASE` no banco):
/// "férias" e "Férias" são a mesma tag.
final class TagLinks {
  TagLinks({
    required AppDatabase database,
    required SyncedWriter writer,
    required String householdId,
    required IdGenerator ids,
  }) : _database = database,
       _writer = writer,
       _householdId = householdId,
       _ids = ids;

  final AppDatabase _database;
  final SyncedWriter _writer;
  final String _householdId;
  final IdGenerator _ids;

  /// Liga o lançamento às tags de [names], criando as que não existem.
  Future<void> link(String transactionId, Iterable<String> names) async {
    final linkedTagIds = (await _activeLinks(transactionId)).keys.toSet();
    for (final name in names) {
      final tagId = await _findOrCreateTag(name);
      if (!linkedTagIds.add(tagId)) continue;
      await _writer.insert(
        _database.transactionTags,
        TransactionTagsCompanion.insert(
          id: _ids.newId(),
          householdId: _householdId,
          transactionId: transactionId,
          tagId: tagId,
          createdAt: '', // os instantes são preenchidos pelo SyncedWriter
          updatedAt: '',
        ),
      );
    }
  }

  /// Deixa o lançamento exatamente com as tags de [names].
  Future<void> replace(String transactionId, List<String> names) async {
    final wanted = <String>{
      for (final name in names) await _findOrCreateTag(name),
    };
    final links = await _activeLinks(transactionId);
    for (final MapEntry(key: tagId, value: linkId) in links.entries) {
      if (!wanted.contains(tagId)) {
        await _writer.softDelete(_database.transactionTags, linkId);
      }
    }
    await link(transactionId, names);
  }

  /// Ligações ativas do lançamento: id da tag → id da ligação.
  Future<Map<String, String>> _activeLinks(String transactionId) async {
    final links = _database.transactionTags;
    final rows =
        await (_database.select(links)..where(
              (link) =>
                  link.transactionId.equals(transactionId) &
                  link.deletedAt.isNull(),
            ))
            .get();
    return {for (final row in rows) row.tagId: row.id};
  }

  Future<String> _findOrCreateTag(String name) async {
    final existing =
        await (_database.select(_database.tags)
              ..where(
                (tag) =>
                    tag.householdId.equals(_householdId) &
                    tag.deletedAt.isNull() &
                    tag.name.equals(name),
              )
              ..limit(1))
            .getSingleOrNull();
    if (existing != null) return existing.id;

    final id = _ids.newId();
    await _writer.insert(
      _database.tags,
      TagsCompanion.insert(
        id: id,
        householdId: _householdId,
        name: name,
        createdAt: '',
        updatedAt: '',
      ),
    );
    return id;
  }
}
