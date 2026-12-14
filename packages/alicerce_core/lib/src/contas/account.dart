import '../shared/money.dart';
import 'account_draft.dart';

/// Depois deste tempo sem atualizar, o saldo informado provavelmente não
/// confere mais com o banco.
const staleBalanceAge = Duration(days: 30);

/// Conta num banco ou instituição (corrente, poupança, carteira...).
///
/// O saldo é o **informado** pela família (conferido no app do banco), não
/// a soma dos lançamentos.
final class Account {
  const Account({
    required this.id,
    required this.institution,
    required this.type,
    required this.colorHex,
    required this.initials,
    required this.balance,
    this.nickname,
    this.ownerPersonId,
    this.balanceUpdatedAt,
  });

  final String id;

  /// Banco ou instituição: "Nubank".
  final String institution;

  /// Apelido opcional, para diferenciar duas contas no mesmo banco.
  final String? nickname;

  /// Titular; `null` = conta conjunta.
  final String? ownerPersonId;
  final AccountType type;

  /// Cor do selo, `#rrggbb`.
  final String colorHex;

  /// Sigla do selo, até 3 letras: "NU".
  final String initials;
  final Money balance;
  final DateTime? balanceUpdatedAt;

  /// "Nubank" ou "Nubank · Reserva".
  String get displayName =>
      nickname == null ? institution : '$institution · $nickname';

  /// Saldo nunca informado ou informado há mais de [staleBalanceAge].
  bool isBalanceStale(DateTime now) {
    final updatedAt = balanceUpdatedAt;
    return updatedAt == null || now.difference(updatedAt) > staleBalanceAge;
  }

  /// Os dados editáveis, para abrir o formulário de edição.
  AccountDraft toDraft() => AccountDraft(
    institution: institution,
    nickname: nickname ?? '',
    ownerPersonId: ownerPersonId,
    type: type,
    colorHex: colorHex,
    initials: initials,
    balance: balance,
  );
}

enum AccountType { checking, savings, investment, wallet, other }
