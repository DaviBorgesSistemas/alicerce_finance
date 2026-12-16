import 'dart:typed_data';

import 'package:alicerce_core/alicerce_core.dart';

import 'statement_values.dart';
import 'xlsx_workbook.dart';

/// Lê as abas "Metas" e "Subcategorias" da planilha de controle da família
/// (`Financeiro 2026.xlsx`). Em "Metas", o nome fica na coluna A e a meta
/// mensal na B; em "Subcategorias", cada coluna é uma categoria (nome na
/// primeira linha) com suas subcategorias embaixo.
///
/// Lança [StatementFileUnrecognized] se não for uma planilha `.xlsx` ou se
/// não tiver a aba "Metas".
SpreadsheetGoals readSpreadsheetGoals(Uint8List bytes) {
  final XlsxWorkbook workbook;
  try {
    workbook = XlsxWorkbook.read(bytes);
  } on UnreadableWorkbook {
    throw const StatementFileUnrecognized(
      'Não consegui abrir esta planilha. Confira se é um arquivo .xlsx do '
      'Excel e se não está corrompido.',
    );
  }

  final sheet = _sheetNamed(workbook, 'metas');
  if (sheet == null) {
    throw const StatementFileUnrecognized(
      'Esta planilha não tem a aba "Metas" do Financeiro.',
    );
  }
  return SpreadsheetGoals(
    rows: [
      for (final row in sheet.rows)
        if (tidyStatementText(row['A'] ?? '').isNotEmpty)
          SpreadsheetGoalRow(
            name: tidyStatementText(row['A']!),
            goal: _goalOf(row['B']),
          ),
    ],
    subcategoryNamesByCategoryName: _subcategoryNamesOf(
      _sheetNamed(workbook, 'subcategorias'),
    ),
  );
}

XlsxSheet? _sheetNamed(XlsxWorkbook workbook, String lowerCaseName) {
  for (final sheet in workbook.sheets) {
    if (sheet.name.trim().toLowerCase() == lowerCaseName) return sheet;
  }
  return null;
}

/// A primeira linha traz o nome de cada categoria; as de baixo, as
/// subcategorias dela, na mesma coluna. Dois cabeçalhos iguais juntam as
/// listas.
Map<String, List<String>> _subcategoryNamesOf(XlsxSheet? sheet) {
  if (sheet == null || sheet.rows.isEmpty) return const {};
  final header = sheet.rows.first;
  final names = <String, List<String>>{};
  for (final MapEntry(key: column, value: categoryText)
      in header.cells.entries) {
    final categoryName = tidyStatementText(categoryText);
    if (categoryName.isEmpty) continue;
    final subcategories = names.putIfAbsent(categoryName, () => []);
    for (final row in sheet.rows.skip(1)) {
      final name = tidyStatementText(row[column] ?? '');
      if (name.isNotEmpty) subcategories.add(name);
    }
  }
  return names;
}

/// Célula vazia ou que não é número = sem meta; valor negativo = sem meta.
///
/// Células de fórmula chegam com ruído de ponto flutuante
/// (`201.48999999999998`), então, se o texto não é um valor com até duas
/// casas, arredonda o número para centavos.
Money? _goalOf(String? text) {
  if (text == null) return null;
  final amount =
      parseStatementAmount(text) ??
      switch (num.tryParse(text.trim())) {
        final number? => Money.fromCents((number * 100).round()),
        null => null,
      };
  if (amount == null || amount.isNegative) return null;
  return amount;
}
