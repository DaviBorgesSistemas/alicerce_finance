import '../contas/account.dart';
import '../familia/person.dart';
import '../lancamentos/payment_means.dart';
import '../shared/search_text.dart';
import 'statement_entry.dart';

/// Os lançamentos de um arquivo, separados pela conta ou cartão que os recebe.
typedef EntriesByMeans = Map<PaymentMeans, List<StatementEntry>>;

/// Uma conta que o arquivo cita pelo banco e pelo titular, como a planilha
/// faz em "Nubank" + "Ana". Ainda não é uma conta cadastrada.
final class StatementAccountHint {
  const StatementAccountHint({required this.institution, this.holderName = ''});

  /// Nome do banco já corrigido: "Nubank".
  final String institution;

  /// Como o arquivo chama o titular; vazio se ele não diz.
  final String holderName;

  /// O titular da família citado no arquivo; `null` se nenhum bate. Aceita só
  /// o primeiro nome: "Ana" acha "Ana Souza".
  Person? findHolder(List<Person> people) {
    final wanted = normalizeForSearch(holderName);
    if (wanted.isEmpty) return null;
    for (final person in people) {
      final name = normalizeForSearch(person.name);
      if (person.isHolder && (name == wanted || name.startsWith('$wanted '))) {
        return person;
      }
    }
    return null;
  }

  /// A conta já cadastrada que corresponde a esta; `null` se não há nenhuma
  /// ou se há mais de uma, porque aí só o usuário sabe qual é.
  Account? findAccount(List<Account> accounts, List<Person> people) {
    final holder = findHolder(people);
    final matches = accounts.where(
      (account) =>
          _isSameInstitution(account) && _isSameHolder(account, holder),
    );
    return matches.length == 1 ? matches.single : null;
  }

  bool _isSameInstitution(Account account) =>
      normalizeForSearch(
        knownInstitutionName(account.institution) ?? account.institution,
      ) ==
      normalizeForSearch(institution);

  bool _isSameHolder(Account account, Person? holder) {
    if (holderName.isEmpty) return true;
    if (holder != null && account.ownerPersonId == holder.id) return true;
    return normalizeForSearch(account.nickname ?? '') ==
        normalizeForSearch(holderName);
  }

  @override
  bool operator ==(Object other) =>
      other is StatementAccountHint &&
      normalizeForSearch(other.institution) ==
          normalizeForSearch(institution) &&
      normalizeForSearch(other.holderName) == normalizeForSearch(holderName);

  @override
  int get hashCode => Object.hash(
    normalizeForSearch(institution),
    normalizeForSearch(holderName),
  );
}

/// Grafias aceitas de cada banco, sem acento e em minúsculas.
const _institutionSpellings = {
  'Nubank': ['nubank', 'nubanck', 'nu bank'],
  'C6 Bank': ['c6', 'c6 bank'],
  'Banco Inter': ['inter', 'banco inter'],
  'Itaú': ['itau', 'banco itau'],
  'Bradesco': ['bradesco', 'banco bradesco'],
  'Santander': ['santander', 'banco santander'],
  'Caixa': ['caixa', 'caixa economica', 'caixa economica federal', 'cef'],
  'Banco do Brasil': ['banco do brasil', 'bb'],
  'PicPay': ['picpay', 'pic pay'],
  'Mercado Pago': ['mercado pago'],
  'PagBank': ['pagbank', 'pagseguro'],
  'BTG Pactual': ['btg', 'btg pactual'],
  'XP': ['xp', 'xp investimentos'],
  'Sicoob': ['sicoob'],
  'Sicredi': ['sicredi'],
  'Neon': ['neon', 'banco neon'],
};

/// O nome certo do banco escrito em [text] ("Nubanck " → "Nubank"); `null` se
/// o texto inteiro não é o nome de um banco conhecido.
String? knownInstitutionName(String text) {
  final written = normalizeForSearch(text);
  for (final MapEntry(key: name, value: spellings)
      in _institutionSpellings.entries) {
    if (spellings.contains(written)) return name;
  }
  return null;
}

/// Põe cada lançamento na conta que o arquivo cita ([meansByHint]) e os
/// outros em [defaultMeans].
///
/// Lança [StateError] se algum lançamento ficar sem destino.
EntriesByMeans splitByAccount(
  List<StatementEntry> entries, {
  required PaymentMeans? defaultMeans,
  required Map<StatementAccountHint, PaymentMeans> meansByHint,
}) {
  final split = <PaymentMeans, List<StatementEntry>>{};
  for (final entry in entries) {
    final hint = entry.accountHint;
    final means = hint == null ? defaultMeans : meansByHint[hint];
    if (means == null) throw StateError('Lançamento sem conta de destino.');
    split.putIfAbsent(means, () => []).add(entry);
  }
  return split;
}
