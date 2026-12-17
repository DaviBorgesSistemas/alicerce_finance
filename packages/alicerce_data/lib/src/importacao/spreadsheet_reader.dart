import 'dart:typed_data';

import 'package:alicerce_core/alicerce_core.dart';

import 'xlsx_workbook.dart';

/// Lê a planilha de controle da família (`Financeiro 2026.xlsx`) como um
/// extrato: cada linha com valor vira um [StatementEntry], com estabelecimento,
/// tag, classificação e categoria escritos nela.
///
/// Abas lidas (as outras, como "Análises" e "Metas", são ignoradas):
/// - **Geral**: as rendas do mês. Todas entram positivas.
/// - **Lançamentos - mês** (`Lançamentos - nov`): as despesas. A planilha
///   guarda o valor **sem sinal**; o sinal vem da classificação (renda e
///   reembolso entram, o resto sai).
///
/// Uma linha sem classificação e com um banco no estabelecimento ("Nubanck",
/// "Ana") cita a conta dela: vira o [StatementEntry.accountHint].
///
/// Uma aba "Lançamentos - mês" cujas datas são de outro mês (cópia do mês
/// anterior, ainda sem as datas ajustadas) não é lida: importá-la repetiria
/// os lançamentos do outro mês. Isso aparece em [StatementReading.issues].
///
/// Lança [StatementFileUnrecognized] se não for uma planilha `.xlsx` ou se
/// não tiver nenhuma das abas acima.
StatementReading readSpreadsheetStatement(
  Uint8List bytes, {
  bool invertSigns = false,
}) {
  final XlsxWorkbook workbook;
  try {
    workbook = XlsxWorkbook.read(bytes);
  } on UnreadableWorkbook {
    throw const StatementFileUnrecognized(
      'Não consegui abrir esta planilha. Confira se é um arquivo .xlsx do '
      'Excel e se não está corrompido.',
    );
  }

  final entries = <StatementEntry>[];
  final issues = <StatementIssue>[];
  final readSheetNames = <String>[];
  var recognizedSheetCount = 0;

  for (final sheet in workbook.sheets) {
    final layout = _layoutOf(sheet.name);
    if (layout == null) continue;
    recognizedSheetCount++;
    final reading = _SheetReader(
      sheet: sheet,
      layout: layout,
      invertSigns: invertSigns,
    ).read();
    issues.addAll(reading.issues);
    if (reading.isSkipped) continue;
    entries.addAll(reading.entries);
    readSheetNames.add(sheet.name);
  }

  if (recognizedSheetCount == 0) {
    throw const StatementFileUnrecognized(
      'Esta planilha não tem as abas "Geral" nem "Lançamentos - mês" do '
      'Financeiro. Se ela tem outro formato, exporte como CSV.',
    );
  }
  return StatementReading(
    source: StatementSource.spreadsheet,
    profileName: readSheetNames.isEmpty
        ? 'Planilha Financeiro'
        : 'Planilha Financeiro (${readSheetNames.join(', ')})',
    entries: entries,
    issues: issues,
  );
}

/// Em que coluna está cada informação, em cada tipo de aba.
final class _SheetLayout {
  const _SheetLayout({
    required this.classificationColumn,
    required this.categoryColumn,
    required this.subcategoryColumn,
    required this.dateColumn,
    required this.merchantColumn,
    required this.descriptionColumn,
    required this.tagColumn,
    required this.amountColumn,
    required this.isIncomeSheet,
    required this.monthOfName,
  });

  final String classificationColumn;
  final String? categoryColumn;
  final String subcategoryColumn;
  final String dateColumn;
  final String merchantColumn;
  final String descriptionColumn;
  final String? tagColumn;
  final String amountColumn;

  /// Aba só de rendas: não há categoria nem sinal a decidir, e as linhas sem
  /// classificação ou data repetem as da linha de cima.
  final bool isIncomeSheet;

  /// Mês (1 a 12) que o nome da aba diz ter, se disser.
  final int? monthOfName;
}

const _incomeSheetLayout = _SheetLayout(
  classificationColumn: 'A',
  categoryColumn: null,
  subcategoryColumn: 'B',
  dateColumn: 'C',
  merchantColumn: 'D',
  descriptionColumn: 'E',
  tagColumn: null,
  amountColumn: 'F',
  isIncomeSheet: true,
  monthOfName: null,
);

_SheetLayout? _layoutOf(String sheetName) {
  final name = normalizeForSearch(sheetName);
  if (name == 'geral') return _incomeSheetLayout;
  if (!name.startsWith('lancamentos')) return null;
  return _SheetLayout(
    classificationColumn: 'A',
    categoryColumn: 'B',
    subcategoryColumn: 'C',
    dateColumn: 'D',
    merchantColumn: 'E',
    descriptionColumn: 'F',
    tagColumn: 'H',
    amountColumn: 'I',
    isIncomeSheet: false,
    monthOfName: _monthOfSheetName(name),
  );
}

const _monthPrefixes = [
  'jan',
  'fev',
  'mar',
  'abr',
  'mai',
  'jun',
  'jul',
  'ago',
  'set',
  'out',
  'nov',
  'dez',
];

/// `lancamentos - nov` → 11; `null` se o nome não termina em um mês.
int? _monthOfSheetName(String normalizedName) {
  final lastWord = normalizedName.split(RegExp(r'[\s-]+')).last;
  if (lastWord.length < 3) return null;
  final index = _monthPrefixes.indexOf(lastWord.substring(0, 3));
  return index == -1 ? null : index + 1;
}

/// Classificações em que o valor da planilha é uma entrada.
const _incomeClassifications = {'renda', 'renda 1', 'renda 2'};

/// Categorias da classificação neutra que são entrada (as outras, como o
/// pagamento de fatura e a transferência, são saída).
const _neutralIncomeCategories = {
  'reembolso',
  'reembolsos',
  'resgate de investimentos',
};

/// Linhas que encerram a lista de lançamentos da aba Geral: abaixo vêm as
/// metas, que não são lançamentos.
const _endOfListMarkers = {'metas', 'total'};

/// Menor número de série do Excel que conta como data (o Excel tem um erro
/// conhecido no calendário de 1900, que não importa para datas recentes).
const _firstReliableDateSerial = 61;
const _lastAcceptedDateSerial = 100000;

final class _SheetReading {
  const _SheetReading({
    required this.entries,
    required this.issues,
    this.isSkipped = false,
  });

  final List<StatementEntry> entries;
  final List<StatementIssue> issues;

  /// A aba inteira ficou de fora (datas de outro mês).
  final bool isSkipped;
}

final class _SheetReader {
  _SheetReader({
    required this.sheet,
    required this.layout,
    required this.invertSigns,
  });

  final XlsxSheet sheet;
  final _SheetLayout layout;
  final bool invertSigns;

  final _entries = <StatementEntry>[];
  final _issues = <StatementIssue>[];

  /// Última classificação, subcategoria e data vistas, para as linhas que as
  /// deixam em branco (só na aba de rendas).
  String _lastClassification = '';
  String _lastSubcategory = '';
  DateTime? _lastDate;

  _SheetReading read() {
    for (final row in sheet.rows) {
      if (row.number == _headerRowNumber) continue;
      if (_isEndOfList(row)) break;
      _readRow(row);
    }
    final strayDate = _firstDateOutsideSheetMonth();
    if (strayDate != null) {
      return _SheetReading(
        entries: const [],
        isSkipped: true,
        issues: [
          StatementIssue(
            lineNumber: _headerRowNumber,
            message:
                'A aba "${sheet.name}" tem lançamentos de outro mês (por '
                'exemplo ${_formatDate(strayDate)}) e não foi importada. '
                'Corrija as datas na planilha e importe de novo.',
          ),
        ],
      );
    }
    return _SheetReading(entries: _entries, issues: _issues);
  }

  static const _headerRowNumber = 1;

  bool _isEndOfList(XlsxRow row) =>
      layout.isIncomeSheet &&
      _endOfListMarkers.contains(
        normalizeForSearch(row[layout.classificationColumn] ?? ''),
      );

  void _readRow(XlsxRow row) {
    final amountText = row[layout.amountColumn];
    if (amountText == null) {
      if (_hasAnyText(row)) _report(row, 'sem valor');
      return;
    }
    final reais = double.tryParse(amountText);
    if (reais == null) {
      return _report(row, 'o valor "$amountText" não é um número');
    }
    final cents = (reais * 100).round();
    if (cents == 0) return _report(row, 'valor zero');

    final classification = _classificationOf(row);
    final date = _dateOf(row);
    if (date == null) {
      return _report(
        row,
        'sem data ou com data inválida (${_describe(row, cents)}); '
        'preencha a data na planilha e importe de novo',
      );
    }

    final categoryName = _clean(row[layout.categoryColumn ?? '']);
    final subcategoryName = _subcategoryOf(row);
    final merchant = _clean(row[layout.merchantColumn]);
    final description = _firstNotEmpty([
      _clean(row[layout.descriptionColumn]),
      subcategoryName,
    ]);
    final signedCents =
        (_isIncome(classification, categoryName) ? 1 : -1) *
        cents *
        (invertSigns ? -1 : 1);

    _entries.add(
      StatementEntry(
        date: date,
        amount: Money.fromCents(signedCents),
        description: description,
        merchant: merchant,
        tagName: _nullIfEmpty(_clean(row[layout.tagColumn ?? ''])),
        classificationName: _nullIfEmpty(classification),
        categoryName: _nullIfEmpty(categoryName),
        accountHint: _accountHintOf(row),
      ),
    );
  }

  /// Com classificação, o banco é só quem recebeu (ex.: financiamento pago à
  /// Caixa), não a conta da família.
  StatementAccountHint? _accountHintOf(XlsxRow row) {
    if (layout.isIncomeSheet) return null;
    if (_clean(row[layout.classificationColumn]).isNotEmpty) return null;
    final institution = knownInstitutionName(
      _clean(row[layout.merchantColumn]),
    );
    if (institution == null) return null;
    return StatementAccountHint(
      institution: institution,
      holderName: _clean(row[layout.descriptionColumn]),
    );
  }

  String _classificationOf(XlsxRow row) {
    final written = _clean(row[layout.classificationColumn]);
    if (!layout.isIncomeSheet) return written;
    if (written.isNotEmpty) _lastClassification = written;
    return _lastClassification;
  }

  String _subcategoryOf(XlsxRow row) {
    final written = _clean(row[layout.subcategoryColumn]);
    if (!layout.isIncomeSheet) return written;
    if (written.isNotEmpty) _lastSubcategory = written;
    return _lastSubcategory;
  }

  DateTime? _dateOf(XlsxRow row) {
    final written = _parseDate(row[layout.dateColumn]);
    if (!layout.isIncomeSheet) return written;
    if (written != null) _lastDate = written;
    return _lastDate;
  }

  bool _isIncome(String classification, String categoryName) {
    if (layout.isIncomeSheet) return true;
    final classificationKey = normalizeForSearch(classification);
    if (_incomeClassifications.contains(classificationKey)) return true;
    return classificationKey == 'neutra' &&
        _neutralIncomeCategories.contains(normalizeForSearch(categoryName));
  }

  /// Alguma coluna de lançamento tem texto (a linha não está em branco).
  bool _hasAnyText(XlsxRow row) => [
    layout.classificationColumn,
    layout.categoryColumn,
    layout.merchantColumn,
    layout.descriptionColumn,
  ].any((column) => column != null && row[column] != null);

  DateTime? _firstDateOutsideSheetMonth() {
    final sheetMonth = layout.monthOfName;
    if (sheetMonth == null) return null;
    for (final entry in _entries) {
      if (entry.date.month != sheetMonth) return entry.date;
    }
    return null;
  }

  void _report(XlsxRow row, String message) => _issues.add(
    StatementIssue(
      lineNumber: row.number,
      message: '"${sheet.name}": $message',
    ),
  );

  /// Data do Excel (número de série, `46327`) ou `13/12/2026`.
  static DateTime? _parseDate(String? text) {
    if (text == null) return null;
    final serial = double.tryParse(text);
    if (serial != null) {
      final days = serial.floor();
      if (days < _firstReliableDateSerial || days > _lastAcceptedDateSerial) {
        return null;
      }
      final utc = DateTime.utc(1899, 12, 30).add(Duration(days: days));
      return DateTime(utc.year, utc.month, utc.day);
    }
    final match = RegExp(
      r'^(\d{1,2})/(\d{1,2})/(\d{4})$',
    ).firstMatch(text.trim());
    if (match == null) return null;
    final (day, month, year) = (
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    );
    final date = DateTime(year, month, day);
    final isRealDate = date.day == day && date.month == month;
    return isRealDate ? date : null;
  }

  /// Para o aviso: "13º Ana, R$ 238,00".
  String _describe(XlsxRow row, int cents) {
    final text = [
      _clean(row[layout.merchantColumn]),
      _clean(row[layout.descriptionColumn]),
    ].where((part) => part.isNotEmpty).join(' ');
    final reais = (cents.abs() / 100).toStringAsFixed(2).replaceAll('.', ',');
    return text.isEmpty ? 'R\$ $reais' : '$text, R\$ $reais';
  }

  static String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';

  /// Sem espaços nas pontas nem repetidos ("Outros " → "Outros").
  static String _clean(String? text) =>
      (text ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');

  static String? _nullIfEmpty(String text) => text.isEmpty ? null : text;

  static String _firstNotEmpty(List<String> candidates) =>
      candidates.firstWhere((text) => text.isNotEmpty, orElse: () => '');
}
