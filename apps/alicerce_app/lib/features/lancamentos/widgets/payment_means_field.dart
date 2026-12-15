import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../payment_means_option.dart';
import 'payment_means_label.dart';

/// Escolha da conta ou do cartão do lançamento.
class PaymentMeansField extends StatelessWidget {
  const PaymentMeansField({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.label = 'Conta ou cartão',
    this.errorText,
    this.helperText,
    this.enabled = true,
  });

  final List<PaymentMeansOption> options;
  final PaymentMeans? selected;
  final ValueChanged<PaymentMeans?> onChanged;
  final String label;
  final String? errorText;

  /// Ex.: "Entra na fatura de janeiro de 2027".
  final String? helperText;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final isKnown = options.any((option) => option.means == selected);
    return DropdownButtonFormField<PaymentMeans>(
      isExpanded: true,
      initialValue: isKnown ? selected : null,
      decoration: InputDecoration(
        labelText: label,
        hintText: 'Escolha',
        errorText: errorText,
        helperText: helperText,
      ),
      items: [
        for (final option in options)
          DropdownMenuItem(
            value: option.means,
            child: PaymentMeansLabel(option: option),
          ),
      ],
      onChanged: enabled ? onChanged : null,
    );
  }
}
