import '../shared/hex_color.dart';
import '../shared/money.dart';
import 'account.dart';

/// O que a família preenche ao cadastrar ou editar uma conta, já limpo
/// (sem espaços sobrando, sigla em maiúsculas).
final class AccountDraft {
  AccountDraft({
    required String institution,
    required this.colorHex,
    String nickname = '',
    String initials = '',
    this.ownerPersonId,
    this.type = AccountType.checking,
    this.balance = Money.zero,
  }) : institution = institution.trim(),
       nickname = nickname.trim().isEmpty ? null : nickname.trim(),
       initials = _initialsOrDefault(initials, institution);

  /// O selo da conta tem espaço para até 3 letras.
  static const maxInitialsLength = 3;

  final String institution;
  final String? nickname;
  final String? ownerPersonId;
  final AccountType type;
  final String colorHex;

  /// Sigla informada ou, se vazia, as duas primeiras letras da instituição.
  final String initials;
  final Money balance;

  /// Problemas que impedem salvar, por campo, prontos para a tela.
  /// Vazio = pode salvar.
  Map<AccountField, String> problems() => {
    if (institution.isEmpty)
      AccountField.institution: 'Informe o banco ou a instituição.',
    if (!isHexColor(colorHex)) AccountField.color: 'Escolha uma cor.',
  };

  bool get isValid => problems().isEmpty;

  static String _initialsOrDefault(String typed, String institution) {
    final typedInitials = _withoutSpacesInUpperCase(typed);
    if (typedInitials.isNotEmpty) {
      return _firstCharacters(typedInitials, maxInitialsLength);
    }
    return _firstCharacters(_withoutSpacesInUpperCase(institution), 2);
  }

  static String _withoutSpacesInUpperCase(String text) =>
      text.replaceAll(RegExp(r'\s'), '').toUpperCase();

  static String _firstCharacters(String text, int count) =>
      text.length <= count ? text : text.substring(0, count);
}

enum AccountField { institution, color }
