import 'dart:typed_data';

import 'package:alicerce_data/src/importacao/xlsx_workbook.dart';
import 'package:test/test.dart';

import 'xlsx_fixture.dart';

void main() {
  test('lê o nome das abas na ordem do arquivo e as células de cada linha', () {
    final bytes = buildXlsx([
      const FixtureSheet('Geral', [
        {'A': 'Classificação', 'B': 'Valor'},
        {'A': 'Renda 1', 'B': 4632.95},
      ]),
      const FixtureSheet('Lançamentos - nov', [
        {'A': 'Despesas obrigatórias'},
      ]),
    ]);

    final workbook = XlsxWorkbook.read(bytes);

    expect(workbook.sheets.map((sheet) => sheet.name), [
      'Geral',
      'Lançamentos - nov',
    ]);
    final income = workbook.sheets.first.rows[1];
    expect(income.number, 2);
    expect(income['A'], 'Renda 1');
    expect(income['B'], '4632.95');
  });

  test('célula que não existe na linha vem como nulo', () {
    final bytes = buildXlsx([
      const FixtureSheet('Geral', [
        {'A': 'Renda 1', 'C': 10},
      ]),
    ]);

    final row = XlsxWorkbook.read(bytes).sheets.single.rows.single;

    expect(row['B'], isNull);
    expect(row.cells.keys, ['A', 'C']);
  });

  test('nome de aba com aspas e sinais é lido por inteiro', () {
    final bytes = buildXlsx([
      const FixtureSheet('Lançamentos & "extras"', [
        {'A': 'x'},
      ]),
    ]);

    expect(
      XlsxWorkbook.read(bytes).sheets.single.name,
      'Lançamentos & "extras"',
    );
  });

  test('arquivo que não é um zip é recusado', () {
    final notAWorkbook = Uint8List.fromList(
      'isto não é uma planilha'.codeUnits,
    );

    expect(
      () => XlsxWorkbook.read(notAWorkbook),
      throwsA(isA<UnreadableWorkbook>()),
    );
  });

  test('zip sem as partes de uma planilha é recusado', () {
    final emptyZip = buildXlsx(const []);

    expect(() => XlsxWorkbook.read(emptyZip), returnsNormally);
    expect(XlsxWorkbook.read(emptyZip).sheets, isEmpty);
  });
}
