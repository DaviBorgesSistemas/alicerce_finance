import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// Uma aba para montar a planilha de teste: o nome e as linhas, cada uma
/// com `coluna → valor`. Texto vai como texto compartilhado; número (`int` ou
/// `double`) vai como número.
final class FixtureSheet {
  const FixtureSheet(this.name, this.rows);

  final String name;
  final List<Map<String, Object>> rows;
}

/// Monta os bytes de um `.xlsx` mínimo, só com o que o leitor usa. Linha `n`
/// da lista é a linha `n + 1` da aba (a primeira é o cabeçalho).
Uint8List buildXlsx(List<FixtureSheet> sheets) {
  final sharedStrings = <String>[];
  int indexOf(String text) {
    final known = sharedStrings.indexOf(text);
    if (known != -1) return known;
    sharedStrings.add(text);
    return sharedStrings.length - 1;
  }

  final archive = Archive();
  void add(String path, String content) =>
      archive.addFile(ArchiveFile.string(path, content));

  for (var index = 0; index < sheets.length; index++) {
    final rows = StringBuffer();
    for (var rowIndex = 0; rowIndex < sheets[index].rows.length; rowIndex++) {
      final number = rowIndex + 1;
      rows.write('<row r="$number">');
      for (final MapEntry(:key, :value)
          in sheets[index].rows[rowIndex].entries) {
        rows.write(switch (value) {
          final String text =>
            '<c r="$key$number" t="s"><v>${indexOf(text)}</v></c>',
          _ => '<c r="$key$number"><v>$value</v></c>',
        });
      }
      rows.write('</row>');
    }
    add(
      'xl/worksheets/sheet${index + 1}.xml',
      '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
          '<sheetData>$rows</sheetData></worksheet>',
    );
  }

  add(
    'xl/workbook.xml',
    '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
        'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
        '<sheets>${[for (var i = 0; i < sheets.length; i++) '<sheet name="${const HtmlEscape(HtmlEscapeMode.attribute).convert(sheets[i].name)}" sheetId="${i + 1}" r:id="rId${i + 1}"/>'].join()}</sheets>'
        '</workbook>',
  );
  add(
    'xl/_rels/workbook.xml.rels',
    '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '${[for (var i = 0; i < sheets.length; i++) '<Relationship Id="rId${i + 1}" Target="worksheets/sheet${i + 1}.xml"/>'].join()}'
        '</Relationships>',
  );
  add(
    'xl/sharedStrings.xml',
    '<sst xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
        '${[for (final text in sharedStrings) '<si><t>${const HtmlEscape().convert(text)}</t></si>'].join()}'
        '</sst>',
  );
  return Uint8List.fromList(ZipEncoder().encode(archive));
}
