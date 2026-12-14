import 'dart:convert';

import '../contas/statement_cycle.dart';
import '../shared/ids.dart';
import '../shared/instant.dart';
import '../shared/stored_date.dart';
import 'backup_document.dart';
import 'backup_failure.dart';

/// O que sai da conversão de um backup do protótipo.
final class PrototypeBackupConversion {
  const PrototypeBackupConversion({
    required this.document,
    required this.skippedTransactionCount,
    required this.notCarriedOver,
  });

  /// Os dados já no formato do backup do Alicerce, prontos para restaurar.
  final BackupDocument document;

  /// Lançamentos do protótipo que não puderam virar lançamentos (valor zero,
  /// data inválida ou conta/cartão que não existe).
  final int skippedTransactionCount;

  /// Partes do protótipo que o app ainda não tem tela para receber, com dados
  /// no arquivo (ex.: "Investimentos"). Mostradas na prévia.
  final List<String> notCarriedOver;
}

/// Converte o arquivo "Exportar backup" do protótipo (estado do
/// `localStorage`, versão 1, valores em reais) para um [BackupDocument] do
/// Alicerce, em centavos e com ids UUID v7.
///
/// O resultado substitui os dados do computador, como qualquer backup: a
/// família, as pessoas, as classificações, as categorias, as contas, os
/// cartões e os lançamentos (com as tags) vêm do arquivo.
///
/// ```dart
/// final conversion = PrototypeBackup.convert(
///   text,
///   schemaVersion: currentSchemaVersion,
///   now: DateTime.now(),
/// );
/// await repository.restore(conversion.document);
/// ```
final class PrototypeBackup {
  const PrototypeBackup._();

  /// Lança [UnreadableBackup] se o texto não for um backup do protótipo e
  /// [InconsistentBackup] se uma conta, cartão ou classificação tiver valor
  /// que o Alicerce não aceita.
  ///
  /// [schemaVersion] é a versão do esquema do banco que vai receber os dados
  /// e [now] é o instante gravado em `created_at` e `updated_at`.
  static PrototypeBackupConversion convert(
    String json, {
    required int schemaVersion,
    required DateTime now,
    IdGenerator ids = const UuidV7Generator(),
  }) {
    final prototype = _readPrototype(json);
    return _Conversion(
      prototype: prototype,
      schemaVersion: schemaVersion,
      now: now,
      ids: ids,
    ).run();
  }

  static Map<String, Object?> _readPrototype(String json) {
    final Object? decoded;
    try {
      decoded = jsonDecode(json);
    } on FormatException {
      throw const UnreadableBackup();
    }
    final isPrototype =
        decoded is Map<String, Object?> &&
        decoded['version'] == 1 &&
        decoded['transactions'] is List<Object?>;
    if (!isPrototype) throw const UnreadableBackup();
    return decoded;
  }
}

/// Seções do estado do protótipo que ainda não têm tela no app, com o nome
/// mostrado ao usuário.
const _sectionsNotCarriedOver = {
  'plan': 'Plano (médias e metas)',
  'projects': 'Projetos',
  'retirement': 'Aposentadoria',
  'investments': 'Investimentos',
  'assets': 'Bens',
  'debts': 'Dívidas e financiamentos',
  'protection': 'Proteção',
};

const _validGroupKinds = {'income', 'expense', 'neutral', 'invest'};
const _defaultEmergencyMonths = 6;
const _maxInitialsLength = 3;

/// Uma conversão em andamento: guarda os ids já gerados para ligar as linhas
/// entre si (lançamento → conta, categoria → classificação).
final class _Conversion {
  _Conversion({
    required this.prototype,
    required this.schemaVersion,
    required this.now,
    required this.ids,
  }) : _instant = formatInstant(now);

  final Map<String, Object?> prototype;
  final int schemaVersion;
  final DateTime now;
  final IdGenerator ids;
  final String _instant;

  late final String _householdId = ids.newId();
  final _personIdByName = <String, String>{};
  final _groupIdByCode = <String, String>{};
  final _categoryIdByCode = <String, String>{};
  final _accountIdByCode = <String, String>{};
  final _cardById = <String, _ConvertedCard>{};
  final _tagIdByName = <String, String>{};

  PrototypeBackupConversion run() {
    final tables = <String, List<BackupRow>>{
      'households': [_householdRow()],
      'people': _peopleRows(),
      'category_groups': _groupRows(),
      'categories': _categoryRows(),
      'accounts': _accountRows(),
      'cards': _cardRows(),
    };
    final batchId = ids.newId();
    final transactions = _TransactionRows();
    _convertTransactions(batchId, transactions);
    tables['import_batches'] = [_batchRow(batchId, transactions)];
    tables['transactions'] = transactions.transactions;
    tables['tags'] = transactions.tags;
    tables['transaction_tags'] = transactions.links;

    return PrototypeBackupConversion(
      document: BackupDocument(
        schemaVersion: schemaVersion,
        exportedAt: now,
        tables: tables,
      ),
      skippedTransactionCount: transactions.skippedCount,
      notCarriedOver: _notCarriedOver(),
    );
  }

  // ---------- Família ----------

  BackupRow _householdRow() {
    final profile = _mapOf(prototype['profile']);
    final emergencyMonths = _intOrNull(prototype['emergencyMonths']);
    return {
      'id': _householdId,
      'name': _text(profile['household']),
      'emergency_months': (emergencyMonths ?? _defaultEmergencyMonths)
          .clamp(1, 36)
          .toInt(),
      'monthly_invest_goal_cents': _nonNegativeCents(prototype['investGoal']),
      ..._timestamps(),
    };
  }

  List<BackupRow> _peopleRows() {
    final profile = _mapOf(prototype['profile']);
    final rows = <BackupRow>[];
    void addPeople(Object? names, String kind) {
      for (final name in _listOf(names)) {
        final personName = _text(name);
        if (personName.isEmpty) continue;
        final id = ids.newId();
        _personIdByName.putIfAbsent(_nameKey(personName), () => id);
        rows.add({
          'id': id,
          'household_id': _householdId,
          'name': personName,
          'kind': kind,
          'sort_order': rows.length,
          ..._timestamps(),
        });
      }
    }

    addPeople(profile['members'], 'titular');
    addPeople(profile['dependents'], 'dependente');
    return rows;
  }

  // ---------- Categorias ----------

  List<BackupRow> _groupRows() {
    final rows = <BackupRow>[];
    for (final raw in _listOf(prototype['groups'])) {
      final group = _mapOf(raw);
      final code = _text(group['id']);
      final kind = _text(group['kind']);
      if (code.isEmpty || !_validGroupKinds.contains(kind)) {
        throw const InconsistentBackup();
      }
      final id = _groupIdByCode.putIfAbsent(code, ids.newId);
      rows.add({
        'id': id,
        'household_id': _householdId,
        'code': code,
        'name': _text(group['name']),
        'kind': kind,
        'color': _text(group['color']),
        'sort_order': rows.length,
        ..._timestamps(),
      });
    }
    return rows;
  }

  List<BackupRow> _categoryRows() {
    final rows = <BackupRow>[];
    for (final raw in _listOf(prototype['categories'])) {
      final category = _mapOf(raw);
      final code = _text(category['id']);
      final groupId = _groupIdByCode[_text(category['group'])];
      if (code.isEmpty || groupId == null) throw const InconsistentBackup();
      final id = _categoryIdByCode.putIfAbsent(code, ids.newId);
      rows.add({
        'id': id,
        'household_id': _householdId,
        'group_id': groupId,
        'code': code,
        'name': _text(category['name']),
        'description': _text(category['desc']),
        'icon': _text(category['icon']),
        'sort_order': rows.length,
        ..._timestamps(),
      });
    }
    return rows;
  }

  // ---------- Contas e cartões ----------

  List<BackupRow> _accountRows() {
    final rows = <BackupRow>[];
    for (final raw in _listOf(prototype['accounts'])) {
      final account = _mapOf(raw);
      final code = _text(account['id']);
      final initials = _text(account['initials']);
      if (code.isEmpty || initials.length > _maxInitialsLength) {
        throw const InconsistentBackup();
      }
      final id = _accountIdByCode.putIfAbsent(code, ids.newId);
      rows.add({
        'id': id,
        'household_id': _householdId,
        'owner_person_id': _personIdByName[_nameKey(_text(account['owner']))],
        'institution': _text(account['bank']),
        'type': 'corrente',
        'color': _text(account['color']),
        'initials': initials.isEmpty ? null : initials,
        'balance_cents': _cents(account['checking']),
        'balance_updated_at': _balanceInstant(account['updatedAt']),
        ..._timestamps(),
      });
    }
    return rows;
  }

  List<BackupRow> _cardRows() {
    final rows = <BackupRow>[];
    for (final raw in _listOf(prototype['cards'])) {
      final card = _mapOf(raw);
      final code = _text(card['id']);
      final last4 = _text(card['last4']);
      final closingDay = _intOrNull(card['closingDay']);
      final dueDay = _intOrNull(card['dueDay']);
      final isValid =
          code.isNotEmpty &&
          RegExp(r'^\d{4}$').hasMatch(last4) &&
          _isDayOfMonth(closingDay) &&
          _isDayOfMonth(dueDay);
      if (!isValid) throw const InconsistentBackup();
      final id = ids.newId();
      _cardById[code] = _ConvertedCard(
        id: id,
        billingDays: BillingDays(closingDay: closingDay!, dueDay: dueDay!),
      );
      rows.add({
        'id': id,
        'household_id': _householdId,
        'owner_person_id': _personIdByName[_nameKey(_text(card['owner']))],
        'name': _text(card['name']),
        'last4': last4,
        'limit_cents': _nonNegativeCents(card['limit']),
        'closing_day': closingDay,
        'due_day': dueDay,
        'color': _text(card['color']),
        ..._timestamps(),
      });
    }
    return rows;
  }

  // ---------- Lançamentos ----------

  void _convertTransactions(String batchId, _TransactionRows output) {
    for (final raw in _listOf(prototype['transactions'])) {
      final transaction = _mapOf(raw);
      final row = _transactionRow(transaction, batchId);
      if (row == null) {
        output.skippedCount++;
        continue;
      }
      output.transactions.add(row);
      _addTag(transaction['tag'], row['id']! as String, output);
    }
  }

  /// `null` se o lançamento não pode existir no Alicerce.
  BackupRow? _transactionRow(Map<String, Object?> transaction, String batchId) {
    final amountCents = _cents(transaction['amount']);
    final date = _storedDateOrNull(transaction['date']);
    final paymentCode = _text(transaction['payment']);
    final accountId = _accountIdByCode[paymentCode];
    final card = _cardById[paymentCode];
    final hasMeans = (accountId == null) != (card == null);
    if (amountCents == 0 || date == null || !hasMeans) return null;

    final categoryCode = transaction['categoryId'];
    return {
      'id': ids.newId(),
      'household_id': _householdId,
      'date': toStoredDate(date),
      'amount_cents': amountCents,
      'category_id': categoryCode is String
          ? _categoryIdByCode[categoryCode]
          : null,
      'merchant': _text(transaction['merchant']),
      'description': _text(transaction['description']),
      'account_id': accountId,
      'card_id': card?.id,
      'statement_month': card?.billingDays.statementMonthOf(date).toString(),
      'import_batch_id': batchId,
      ..._timestamps(),
    };
  }

  /// O protótipo tem uma tag por lançamento; o Alicerce, várias, e o nome da
  /// tag é único por família sem diferenciar maiúsculas.
  void _addTag(Object? rawTag, String transactionId, _TransactionRows output) {
    final name = _text(rawTag);
    if (name.isEmpty) return;
    final tagId = _tagIdByName.putIfAbsent(_nameKey(name), () {
      final id = ids.newId();
      output.tags.add({
        'id': id,
        'household_id': _householdId,
        'name': name,
        ..._timestamps(),
      });
      return id;
    });
    output.links.add({
      'id': ids.newId(),
      'household_id': _householdId,
      'transaction_id': transactionId,
      'tag_id': tagId,
      ..._timestamps(),
    });
  }

  BackupRow _batchRow(String batchId, _TransactionRows transactions) => {
    'id': batchId,
    'household_id': _householdId,
    'source': 'backup_prototipo',
    'total_rows': transactions.transactions.length + transactions.skippedCount,
    'inserted': transactions.transactions.length,
    'duplicates': 0,
    ..._timestamps(),
  };

  // ---------- Leitura tolerante, mas sem adivinhar ----------

  List<String> _notCarriedOver() => [
    for (final MapEntry(:key, :value) in _sectionsNotCarriedOver.entries)
      if (_hasContent(prototype[key])) value,
  ];

  static bool _hasContent(Object? section) => switch (section) {
    null => false,
    final List<Object?> list => list.isNotEmpty,
    final Map<String, Object?> map => map.values.any(_hasContent),
    final num number => number != 0,
    final String text => text.isNotEmpty,
    _ => true,
  };

  BackupRow _timestamps() => {'created_at': _instant, 'updated_at': _instant};

  static String _text(Object? value) => value is String ? value.trim() : '';

  static String _nameKey(String name) => name.toLowerCase();

  static Map<String, Object?> _mapOf(Object? value) =>
      value is Map<String, Object?> ? value : throw const UnreadableBackup();

  static List<Object?> _listOf(Object? value) =>
      value is List<Object?> ? value : throw const UnreadableBackup();

  static int? _intOrNull(Object? value) => value is num ? value.toInt() : null;

  /// Reais do protótipo (`4632.95`) em centavos, arredondando ao centavo.
  static int _cents(Object? reais) => reais is num ? (reais * 100).round() : 0;

  static int _nonNegativeCents(Object? reais) {
    final cents = _cents(reais);
    return cents < 0 ? 0 : cents;
  }

  static bool _isDayOfMonth(int? day) => day != null && day >= 1 && day <= 31;

  static DateTime? _storedDateOrNull(Object? value) {
    if (value is! String) return null;
    try {
      return parseStoredDate(value);
    } on FormatException {
      return null;
    }
  }

  static String? _balanceInstant(Object? updatedAt) {
    final date = _storedDateOrNull(updatedAt);
    return date == null
        ? null
        : formatInstant(DateTime.utc(date.year, date.month, date.day));
  }
}

final class _ConvertedCard {
  const _ConvertedCard({required this.id, required this.billingDays});

  final String id;
  final BillingDays billingDays;
}

/// As linhas dos lançamentos, das tags e das ligações entre os dois, juntas
/// porque nascem na mesma passada.
final class _TransactionRows {
  final transactions = <BackupRow>[];
  final tags = <BackupRow>[];
  final links = <BackupRow>[];
  var skippedCount = 0;
}
