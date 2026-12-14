import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

/// Maior tamanho, descompactado, de cada parte de uma planilha. Protege de
/// um arquivo pequeno que se expande em gigabytes ("zip bomb").
const maxXlsxPartBytes = 50 * 1024 * 1024;

/// Não é uma planilha `.xlsx` que dê para ler (corrompida, de outro formato
/// ou grande demais depois de descompactada).
final class UnreadableWorkbook implements Exception {
  const UnreadableWorkbook();

  @override
  String toString() => 'Não foi possível abrir a planilha.';
}

/// Uma linha da aba: número da linha (como no Excel, a partir de 1) e as
/// células com texto, pela letra da coluna (`A`, `B`...). Célula vazia não
/// aparece. Números e datas vêm como o texto cru que está no arquivo
/// (`46327`, `4632.95`).
final class XlsxRow {
  const XlsxRow({required this.number, required this.cells});

  final int number;
  final Map<String, String> cells;

  String? operator [](String column) => cells[column];
}

final class XlsxSheet {
  const XlsxSheet({required this.name, required this.rows});

  final String name;
  final List<XlsxRow> rows;
}

/// O que dá para ler de uma planilha `.xlsx`: o nome e as células de cada
/// aba, sem fórmulas nem formatação. Nada do arquivo é executado.
final class XlsxWorkbook {
  const XlsxWorkbook._(this.sheets);

  /// Lê [bytes]. Lança [UnreadableWorkbook] se não for um `.xlsx` válido.
  factory XlsxWorkbook.read(Uint8List bytes) {
    try {
      return XlsxWorkbook._(_readSheets(ZipDecoder().decodeBytes(bytes)));
    } on UnreadableWorkbook {
      rethrow;
    } on Object {
      // O zip e o XML de um arquivo malformado lançam tipos variados.
      throw const UnreadableWorkbook();
    }
  }

  /// As abas, na ordem do arquivo.
  final List<XlsxSheet> sheets;

  static List<XlsxSheet> _readSheets(Archive archive) {
    final workbook = _xmlOf(archive, 'xl/workbook.xml');
    final relationships = _xmlOf(archive, 'xl/_rels/workbook.xml.rels');
    final sharedStrings = _readSharedStrings(archive);

    final pathByRelationshipId = {
      for (final relationship in relationships.findAllElements('Relationship'))
        relationship.getAttribute('Id')!: _resolveWorkbookPath(
          relationship.getAttribute('Target')!,
        ),
    };
    return [
      for (final sheet in workbook.findAllElements('sheet'))
        XlsxSheet(
          name: sheet.getAttribute('name')!,
          rows: _readRows(
            _xmlOf(
              archive,
              pathByRelationshipId[sheet.attributes
                  .firstWhere((attribute) => attribute.name.local == 'id')
                  .value]!,
            ),
            sharedStrings,
          ),
        ),
    ];
  }

  /// `worksheets/sheet1.xml` ou `/xl/worksheets/sheet1.xml`, como aparece nas
  /// relações, vira o caminho dentro do zip.
  static String _resolveWorkbookPath(String target) =>
      target.startsWith('/') ? target.substring(1) : 'xl/$target';

  static XmlDocument _xmlOf(Archive archive, String path) {
    final file = archive.findFile(path);
    if (file == null || file.size > maxXlsxPartBytes) {
      throw const UnreadableWorkbook();
    }
    return XmlDocument.parse(utf8.decode(file.content));
  }

  /// A tabela de textos compartilhados: as células com `t="s"` guardam só a
  /// posição do texto nela. Planilha sem textos não a tem.
  static List<String> _readSharedStrings(Archive archive) {
    if (archive.findFile('xl/sharedStrings.xml') == null) return const [];
    final document = _xmlOf(archive, 'xl/sharedStrings.xml');
    return [for (final item in document.findAllElements('si')) _textOf(item)];
  }

  /// O texto de um `<si>` ou `<is>`: um `<t>` direto, ou vários trechos
  /// formatados (`<r><t>`). O trecho fonético (`<rPh>`) não faz parte.
  static String _textOf(XmlElement element) => element.childElements
      .where((child) => child.name.local == 't' || child.name.local == 'r')
      .expand(
        (child) => child.name.local == 't'
            ? [child]
            : child.childElements.where((part) => part.name.local == 't'),
      )
      .map((text) => text.innerText)
      .join();

  static List<XlsxRow> _readRows(
    XmlDocument sheet,
    List<String> sharedStrings,
  ) {
    final rows = <XlsxRow>[];
    for (final row in sheet.findAllElements('row')) {
      final number = int.tryParse(row.getAttribute('r') ?? '');
      if (number == null) continue;
      final cells = <String, String>{};
      for (final cell in row.findElements('c')) {
        final reference = cell.getAttribute('r');
        final text = _cellText(cell, sharedStrings);
        if (reference == null || text == null || text.isEmpty) continue;
        cells[_columnOf(reference)] = text;
      }
      rows.add(XlsxRow(number: number, cells: cells));
    }
    return rows;
  }

  static String? _cellText(XmlElement cell, List<String> sharedStrings) {
    final type = cell.getAttribute('t');
    if (type == 'inlineStr') {
      final inline = cell.getElement('is');
      return inline == null ? null : _textOf(inline);
    }
    final value = cell.getElement('v')?.innerText;
    if (value == null || type != 's') return value;
    final index = int.tryParse(value);
    if (index == null || index < 0 || index >= sharedStrings.length) {
      return null;
    }
    return sharedStrings[index];
  }

  /// `AB12` → `AB`.
  static String _columnOf(String cellReference) =>
      cellReference.replaceAll(RegExp(r'[^A-Za-z]'), '').toUpperCase();
}
