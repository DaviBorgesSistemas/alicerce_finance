import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../ui/format/formatters.dart';

/// Em quantas vezes a compra no cartão foi parcelada, com o valor de cada
/// parcela embaixo ("3x de R$ 33,34").
class InstallmentsField extends StatelessWidget {
  const InstallmentsField({
    super.key,
    required this.count,
    required this.total,
    required this.onChanged,
    this.errorText,
    this.enabled = true,
  });

  final int count;

  /// Valor total da compra, se já digitado.
  final Money? total;
  final ValueChanged<int> onChanged;
  final String? errorText;
  final bool enabled;

  String? get _installmentPreview {
    final total = this.total;
    if (count < 2 || total == null || !total.isPositive) return null;
    final first = total.splitInto(count).first;
    return '${count}x de ${Formatters.money(first)}';
  }

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<int>(
      isExpanded: true,
      initialValue: count,
      decoration: InputDecoration(
        labelText: 'Parcelas',
        helperText: _installmentPreview ?? 'O valor é o total da compra.',
        errorText: errorText,
      ),
      items: [
        const DropdownMenuItem(value: 1, child: Text('À vista')),
        for (var times = 2; times <= TransactionDraft.maxInstallments; times++)
          DropdownMenuItem(value: times, child: Text('${times}x')),
      ],
      onChanged: enabled
          ? (times) {
              if (times != null) onChanged(times);
            }
          : null,
    );
  }
}
