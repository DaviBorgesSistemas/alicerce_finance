import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../ui/format/formatters.dart';
import '../../payment_means_option.dart';
import '../import_account_entry.dart';

/// Para onde vão os lançamentos que não dizem a conta.
sealed class DefaultDestination {
  const DefaultDestination();

  /// `null` enquanto a conta do formulário não foi criada.
  PaymentMeans? get means;
}

/// Uma conta que está sendo preenchida no formulário.
final class FormAccountDestination extends DefaultDestination {
  const FormAccountDestination(this.entry);

  final ImportAccountEntry entry;

  @override
  PaymentMeans? get means => entry.means;

  @override
  bool operator ==(Object other) =>
      other is FormAccountDestination && identical(other.entry, entry);

  @override
  int get hashCode => identityHashCode(entry);
}

/// Uma conta ou um cartão já cadastrado.
final class RegisteredDestination extends DefaultDestination {
  const RegisteredDestination(this.means);

  @override
  final PaymentMeans means;

  @override
  bool operator ==(Object other) =>
      other is RegisteredDestination && other.means == means;

  @override
  int get hashCode => means.hashCode;
}

/// Escolha da conta dos lançamentos que não dizem a conta, entre as do
/// formulário e as já cadastradas.
class ImportDefaultDestinationField extends StatelessWidget {
  const ImportDefaultDestinationField({
    super.key,
    required this.entryCount,
    required this.formAccounts,
    required this.options,
    required this.selected,
    required this.errorText,
    required this.onChanged,
  });

  final int entryCount;
  final List<ImportAccountEntry> formAccounts;
  final List<PaymentMeansOption> options;
  final DefaultDestination? selected;
  final String? errorText;

  /// `null` desativa o campo.
  final ValueChanged<DefaultDestination?>? onChanged;

  @override
  Widget build(BuildContext context) {
    final count = Formatters.count(entryCount, 'lançamento', 'lançamentos');
    return DropdownButtonFormField<DefaultDestination>(
      // Recria o campo quando a lista muda, para a escolha nunca apontar para
      // uma conta retirada do formulário.
      key: ValueKey(formAccounts.length),
      isExpanded: true,
      initialValue: selected,
      decoration: InputDecoration(
        labelText: '$count sem conta no arquivo: pôr em',
        hintText: 'Escolha',
        errorText: errorText,
      ),
      items: [
        for (final entry in formAccounts)
          DropdownMenuItem(
            value: FormAccountDestination(entry),
            child: Text(entry.label, overflow: TextOverflow.ellipsis),
          ),
        for (final option in options)
          DropdownMenuItem(
            value: RegisteredDestination(option.means),
            child: Text(option.label, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: onChanged,
    );
  }
}
