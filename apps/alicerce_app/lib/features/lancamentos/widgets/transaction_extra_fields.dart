import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../ui/field_pair.dart';
import '../../../ui/owner_field.dart';
import 'payment_method_field.dart';

/// Campos opcionais do lançamento: forma de pagamento, titular, tags e
/// observações.
class TransactionExtraFields extends StatelessWidget {
  const TransactionExtraFields({
    super.key,
    required this.people,
    required this.paymentMethod,
    required this.onPaymentMethodChanged,
    required this.personId,
    required this.onPersonChanged,
    required this.tags,
    required this.notes,
    required this.onSubmitted,
    required this.enabled,
  });

  final List<Person> people;
  final PaymentMethod? paymentMethod;
  final ValueChanged<PaymentMethod?> onPaymentMethodChanged;
  final String? personId;
  final ValueChanged<String?> onPersonChanged;
  final TextEditingController tags;
  final TextEditingController notes;

  /// `Enter` nas tags: salva o formulário.
  final VoidCallback onSubmitted;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        FieldPair(
          first: PaymentMethodField(
            selected: paymentMethod,
            enabled: enabled,
            onChanged: onPaymentMethodChanged,
          ),
          second: OwnerField(
            people: people,
            ownerPersonId: personId,
            noOwnerLabel: 'Não informado',
            enabled: enabled,
            onChanged: onPersonChanged,
          ),
        ),
        TextFormField(
          controller: tags,
          enabled: enabled,
          onFieldSubmitted: (_) => onSubmitted(),
          decoration: const InputDecoration(
            labelText: 'Tags (opcional)',
            hintText: 'Ex.: Férias, Reembolso',
            helperText: 'Separe por vírgula.',
          ),
        ),
        TextFormField(
          controller: notes,
          enabled: enabled,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(labelText: 'Observações'),
        ),
      ],
    );
  }
}
