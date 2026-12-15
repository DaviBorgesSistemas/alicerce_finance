import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../payment_method_label.dart';

/// Forma de pagamento (pix, boleto...), opcional.
class PaymentMethodField extends StatelessWidget {
  const PaymentMethodField({
    super.key,
    required this.selected,
    required this.onChanged,
    this.enabled = true,
  });

  final PaymentMethod? selected;
  final ValueChanged<PaymentMethod?> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<PaymentMethod?>(
      isExpanded: true,
      initialValue: selected,
      decoration: const InputDecoration(labelText: 'Forma de pagamento'),
      items: [
        const DropdownMenuItem(child: Text('Não informada')),
        for (final method in PaymentMethod.values)
          DropdownMenuItem(value: method, child: Text(method.label)),
      ],
      onChanged: enabled ? onChanged : null,
    );
  }
}
