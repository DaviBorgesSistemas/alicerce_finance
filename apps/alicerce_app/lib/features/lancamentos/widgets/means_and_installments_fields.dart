import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../payment_means_option.dart';
import 'installments_field.dart';
import 'payment_means_field.dart';

/// Conta ou cartão e, nas compras no cartão, as parcelas.
class MeansAndInstallmentsFields extends StatelessWidget {
  const MeansAndInstallmentsFields({
    super.key,
    required this.options,
    required this.means,
    required this.meansError,
    required this.statementHint,
    required this.onMeansChanged,
    required this.showsInstallments,
    required this.installmentCount,
    required this.total,
    required this.installmentsError,
    required this.onInstallmentsChanged,
    required this.enabled,
  });

  final List<PaymentMeansOption> options;
  final PaymentMeans? means;
  final String? meansError;

  /// "Entra na fatura de janeiro de 2027".
  final String? statementHint;
  final ValueChanged<PaymentMeans?> onMeansChanged;
  final bool showsInstallments;
  final int installmentCount;
  final Money? total;
  final String? installmentsError;
  final ValueChanged<int> onInstallmentsChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        PaymentMeansField(
          options: options,
          selected: means,
          enabled: enabled,
          errorText: meansError,
          helperText: statementHint,
          onChanged: onMeansChanged,
        ),
        if (showsInstallments)
          InstallmentsField(
            count: installmentCount,
            total: total,
            enabled: enabled,
            errorText: installmentsError,
            onChanged: onInstallmentsChanged,
          ),
      ],
    );
  }
}
