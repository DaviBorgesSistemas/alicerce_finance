import 'dart:io';

/// Os arquivos de referência em `docs/banco/` são a especificação; o pacote
/// usa cópias geradas a partir deles. Este script gera as cópias, e o teste
/// `reference_files_test.dart` falha se elas ficarem desatualizadas.
///
/// Rode na pasta `packages/alicerce_data`:
/// `dart run tool/reference_files.dart` e depois `dart run build_runner build -d`.
void main() {
  for (final file in referenceFiles()) {
    File(file.targetPath).writeAsStringSync(file.expectedContent());
    stdout.writeln('Gerado: ${file.targetPath}');
  }
}

/// Uma cópia gerada de um arquivo de `docs/banco/`.
final class ReferenceFile {
  const ReferenceFile({
    required this.sourcePath,
    required this.targetPath,
    required this.convert,
  });

  final String sourcePath;
  final String targetPath;
  final String Function(String source) convert;

  String expectedContent() => convert(File(sourcePath).readAsStringSync());
}

List<ReferenceFile> referenceFiles() => [
  ReferenceFile(
    sourcePath: '../../docs/banco/schema.sql',
    targetPath: 'lib/src/db/schema.drift',
    convert: _schemaToDrift,
  ),
  ReferenceFile(
    sourcePath: '../../docs/banco/categorias-padrao.json',
    targetPath: 'lib/src/seed/default_categories_json.dart',
    convert: _jsonToDartConstant,
  ),
];

const _generatedNotice = 'GERADO por tool/reference_files.dart. Não edite.';

/// Nome da classe de linha quando o singular que o drift deduz do nome da
/// tabela sai errado (ex.: `people` viraria `PeopleData`) ou quando o core
/// já tem uma entidade com o nome (sufixo `Row`: `Account` é do core,
/// `AccountRow` é a linha da tabela).
const _rowClassNames = {
  'people': 'PersonRow',
  'accounts': 'AccountRow',
  'cards': 'CardRow',
  'category_groups': 'CategoryGroupRow',
  'categories': 'CategoryRow',
  'categorization_rules': 'CategorizationRuleRow',
  'transactions': 'TransactionRow',
  'tags': 'TagRow',
  'transaction_tags': 'TransactionTagRow',
  'budget_entries': 'BudgetEntryRow',
  'subcategory_budget_entries': 'SubcategoryBudgetEntryRow',
  'subcategories': 'SubcategoryRow',
  'monthly_goal_shares': 'MonthlyGoalShareRow',
  'investments': 'InvestmentRow',
  'investment_balances': 'InvestmentBalanceRow',
  'assets': 'PossessionRow',
  'projects': 'ProjectRow',
  'retirement_plans': 'RetirementPlanRow',
  'debts': 'DebtRow',
  'net_worth_snapshots': 'NetWorthSnapshotRow',
  'protection_needs': 'ProtectionNeedRow',
  'insurance_policies': 'InsurancePolicyRow',
  'import_batches': 'ImportBatch',
  'audit_log': 'AuditEntry',
  'sync_outbox': 'OutboxEntry',
};

final _createTable = RegExp(r'^CREATE TABLE (\w+)');

/// Converte o SQL de referência para o formato `.drift`:
/// - remove os PRAGMA (o drift não aceita; as chaves estrangeiras são
///   ligadas na abertura do banco);
/// - acrescenta `AS <Classe>` nas tabelas de [_rowClassNames].
String _schemaToDrift(String schemaSql) {
  final output = <String>[];
  String? currentTable;
  for (final line in schemaSql.replaceAll('\r\n', '\n').split('\n')) {
    if (line.trimLeft().startsWith('PRAGMA')) continue;
    currentTable = _createTable.firstMatch(line)?.group(1) ?? currentTable;
    final rowClass = _rowClassNames[currentTable];
    if (rowClass != null && line.startsWith(') STRICT;')) {
      output.add(line.replaceFirst(') STRICT;', ') STRICT AS $rowClass;'));
      currentTable = null;
    } else {
      output.add(line);
    }
  }
  return '-- $_generatedNotice\n'
      '-- Fonte: docs/banco/schema.sql\n'
      '${output.join('\n')}';
}

/// Um app compilado não lê arquivos do pacote em tempo de execução; o JSON
/// vai embutido numa constante.
String _jsonToDartConstant(String json) {
  final normalized = json.replaceAll('\r\n', '\n').trimRight();
  if (normalized.contains("'''")) {
    throw const FormatException('O JSON não pode conter três aspas simples.');
  }
  return '// $_generatedNotice\n'
      '// Fonte: docs/banco/categorias-padrao.json\n'
      '\n'
      "/// Classificações e categorias padrão, no formato de\n"
      "/// `docs/banco/categorias-padrao.json`.\n"
      "const defaultCategoriesJson = r'''\n$normalized\n''';\n";
}
