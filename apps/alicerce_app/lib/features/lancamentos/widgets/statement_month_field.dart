import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../ui/format/formatters.dart';

/// Escolha da fatura de um lançamento de cartão: a que sai da data da compra
/// ou outra, quando o banco lançou a compra em outro mês.
class StatementMonthField extends StatelessWidget {
  const StatementMonthField({
    super.key,
    required this.automaticMonth,
    required this.manualMonth,
    required this.onChanged,
    this.isInstallmentPurchase = false,
    this.enabled = true,
  });

  /// Quantos meses antes e depois da fatura pela data a lista oferece.
  static const monthsBefore = 2;
  static const monthsAfter = 3;

  /// A fatura calculada pela data da compra e pelos dias do cartão.
  final Month automaticMonth;

  /// A fatura escolhida à mão; `null` = a automática.
  final Month? manualMonth;

  /// Recebe `null` quando a família volta para a fatura pela data.
  final ValueChanged<Month?> onChanged;

  /// Compra parcelada: a escolha vale para a 1ª parcela.
  final bool isInstallmentPurchase;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final selected = manualMonth ?? automaticMonth;
    return DropdownButtonFormField<Month>(
      key: ValueKey((automaticMonth, manualMonth)),
      isExpanded: true,
      initialValue: selected,
      decoration: InputDecoration(
        labelText: 'Fatura',
        helperText: _helperText,
        helperMaxLines: 3,
      ),
      items: [
        for (final month in _months(selected))
          DropdownMenuItem(value: month, child: Text(_label(month))),
      ],
      onChanged: enabled
          ? (month) => onChanged(month == automaticMonth ? null : month)
          : null,
    );
  }

  String get _helperText {
    final subject = isInstallmentPurchase ? '1ª parcela' : 'compra';
    return manualMonth == null
        ? 'A $subject entra na fatura calculada pela data e pelo fechamento '
              'do cartão. Escolha outro mês se o banco lançou em outra.'
        : 'Fatura escolhida por você. Mudar a data ou o cartão volta ao '
              'cálculo automático.';
  }

  List<Month> _months(Month selected) => {
    for (var offset = -monthsBefore; offset <= monthsAfter; offset++)
      automaticMonth.plus(offset),
    selected,
  }.toList()..sort((a, b) => a.compareTo(b));

  String _label(Month month) => month == automaticMonth
      ? '${Formatters.month(month)} (pela data)'
      : Formatters.month(month);
}
