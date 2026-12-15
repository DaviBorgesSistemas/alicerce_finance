import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/money_text.dart';

/// Rodapé da tabela: quantos lançamentos estão exibidos e a soma deles.
class TransactionsFooter extends StatelessWidget {
  const TransactionsFooter({
    super.key,
    required this.count,
    required this.total,
  });

  final int count;
  final Money total;

  @override
  Widget build(BuildContext context) {
    final style = AppTypography.small().copyWith(color: context.colors.muted);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
      child: Row(
        children: [
          Expanded(
            child: Text(
              Formatters.count(count, 'lançamento', 'lançamentos'),
              style: style,
            ),
          ),
          Text('Total exibido: ', style: style),
          MoneyText(total, tone: MoneyTone.signed, weight: FontWeight.w700),
        ],
      ),
    );
  }
}
