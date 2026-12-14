import 'package:sqlite3/sqlite3.dart';

/// Colunas (nome, tipo, obrigatoriedade, padrão, chave), chaves estrangeiras
/// e índices (colunas, único, parcial) de cada tabela, em ordem estável.
Map<String, Object> describeStructure(Database database) {
  final tables = database
      .select(
        "SELECT name, strict FROM pragma_table_list "
        "WHERE schema = 'main' AND name NOT LIKE 'sqlite_%' ORDER BY name",
      )
      .map((row) => (row['name'] as String, row['strict'] as int));

  return {
    for (final (table, strict) in tables)
      table: {
        'strict': strict,
        'columns': database
            .select(
              'SELECT name, type, "notnull", dflt_value, pk '
              'FROM pragma_table_info(?)',
              [table],
            )
            .map((row) => row.values.join(' | '))
            .toList(),
        'foreignKeys': database
            .select(
              'SELECT "from", "table", "to" FROM pragma_foreign_key_list(?) '
              'ORDER BY "from"',
              [table],
            )
            .map((row) => row.values.join(' -> '))
            .toList(),
        'indexes': database
            .select(
              "SELECT name, \"unique\", partial FROM pragma_index_list(?) "
              "WHERE origin = 'c' ORDER BY name",
              [table],
            )
            .map((index) {
              final columns = database
                  .select(
                    'SELECT name FROM pragma_index_info(?) ORDER BY seqno',
                    [index['name']],
                  )
                  .map((column) => column['name'])
                  .join(', ');
              return '${index['name']} ($columns) '
                  'unique=${index['unique']} partial=${index['partial']}';
            })
            .toList(),
      },
  };
}
