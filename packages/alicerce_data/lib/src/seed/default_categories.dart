import 'dart:convert';

import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../sync/synced_writer.dart';
import 'default_categories_json.dart';

/// Cria as classificações e categorias padrão para a família
/// [householdId], cada família com a sua cópia editável.
///
/// Os `code` (ex.: `obrig`, `mercado`) identificam as padrão para as regras
/// e importações; o banco não deixa repetir o mesmo `code` na família.
Future<void> seedDefaultCategories({
  required AppDatabase database,
  required SyncedWriter writer,
  required IdGenerator ids,
  required String householdId,
}) => database.transaction(() async {
  for (final group in _defaultGroups()) {
    final groupId = ids.newId();
    await writer.insert(
      database.categoryGroups,
      CategoryGroupsCompanion.insert(
        id: groupId,
        householdId: householdId,
        code: Value(group.code),
        name: group.name,
        kind: group.kind,
        color: Value(group.color),
        sortOrder: Value(group.sortOrder),
        createdAt: '', // os instantes são preenchidos pelo SyncedWriter
        updatedAt: '',
      ),
    );
    for (final category in group.categories) {
      await writer.insert(
        database.categories,
        CategoriesCompanion.insert(
          id: ids.newId(),
          householdId: householdId,
          groupId: groupId,
          code: Value(category.code),
          name: category.name,
          description: Value(category.description),
          icon: Value(category.icon),
          sortOrder: Value(category.sortOrder),
          createdAt: '',
          updatedAt: '',
        ),
      );
    }
  }
});

const _supportedFormatVersion = 1;

typedef _Group = ({
  String code,
  String name,
  String kind,
  String color,
  int sortOrder,
  List<_Category> categories,
});

typedef _Category = ({
  String code,
  String name,
  String description,
  String icon,
  int sortOrder,
});

List<_Group> _defaultGroups() {
  final document = jsonDecode(defaultCategoriesJson) as Map<String, Object?>;
  final version = document['formatVersion'];
  if (version != _supportedFormatVersion) {
    throw FormatException('categorias-padrao.json: formatVersion $version');
  }
  return [
    for (final group in document['groups']! as List<Object?>)
      if (group case {
        'code': String code,
        'name': String name,
        'kind': String kind,
        'color': String color,
        'sortOrder': int sortOrder,
        'categories': List<Object?> categories,
      })
        (
          code: code,
          name: name,
          kind: kind,
          color: color,
          sortOrder: sortOrder,
          categories: [for (final category in categories) _category(category)],
        )
      else
        throw FormatException('categorias-padrao.json: grupo inválido', group),
  ];
}

_Category _category(Object? json) => switch (json) {
  {
    'code': String code,
    'name': String name,
    'description': String description,
    'icon': String icon,
    'sortOrder': int sortOrder,
  } =>
    (
      code: code,
      name: name,
      description: description,
      icon: icon,
      sortOrder: sortOrder,
    ),
  _ => throw FormatException(
    'categorias-padrao.json: categoria inválida',
    json,
  ),
};
