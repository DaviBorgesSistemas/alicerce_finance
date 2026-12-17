import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/swatch_palette.dart';

/// Uma conta no formulário da importação: o que está digitado nela ou a
/// conta já cadastrada que o usuário escolheu no lugar.
final class ImportAccountEntry {
  ImportAccountEntry({this.hint, String institution = '', this.ownerPersonId})
    : institution = TextEditingController(text: institution),
      nickname = TextEditingController(text: hint?.holderName ?? '');

  /// Uma conta citada no arquivo, já com o banco e o titular preenchidos.
  ImportAccountEntry.identified(
    StatementAccountHint hint, {
    required List<Person> people,
  }) : this(
         hint: hint,
         institution: hint.institution,
         ownerPersonId: hint.findHolder(people)?.id,
       );

  /// A conta citada no arquivo; `null` se o usuário a acrescentou.
  final StatementAccountHint? hint;
  final TextEditingController institution;
  final TextEditingController nickname;
  String? ownerPersonId;
  AccountType type = AccountType.checking;
  Money? balance = Money.zero;

  /// A conta ou o cartão cadastrado a usar, em vez de criar uma conta.
  PaymentMeans? existingMeans;

  /// Preenchida quando a conta é criada, para uma nova tentativa depois de
  /// um erro não criar a mesma conta outra vez.
  AccountMeans? createdMeans;

  PaymentMeans? get means => existingMeans ?? createdMeans;

  AccountDraft toDraft() => AccountDraft(
    institution: institution.text,
    nickname: nickname.text,
    ownerPersonId: ownerPersonId,
    type: type,
    colorHex: SwatchPalette.defaultAccountHex,
    balance: balance ?? Money.zero,
  );

  /// "Nubank · Ana", para a lista de destinos.
  String get label {
    final draft = toDraft();
    if (draft.institution.isEmpty) return 'Conta sem nome';
    final nickname = draft.nickname;
    return nickname == null
        ? draft.institution
        : '${draft.institution} · $nickname';
  }

  void dispose() {
    institution.dispose();
    nickname.dispose();
  }
}
