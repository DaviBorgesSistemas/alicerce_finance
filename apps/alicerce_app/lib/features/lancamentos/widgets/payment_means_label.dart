import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/bank_badge.dart';
import '../../../ui/hex_color.dart';
import '../payment_means_option.dart';

/// Conta (selo com a sigla) ou cartão (retângulo na cor do cartão) com o
/// nome ao lado. Sem [option], a conta ou o cartão foram excluídos.
class PaymentMeansLabel extends StatelessWidget {
  const PaymentMeansLabel({super.key, required this.option});

  final PaymentMeansOption? option;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final option = this.option;
    final style = AppTypography.small(weight: FontWeight.w600);
    if (option == null) {
      return Text(
        'Conta ou cartão excluído',
        style: style.copyWith(color: colors.muted),
        overflow: TextOverflow.ellipsis,
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        if (option.isCard)
          _CardMark(colorHex: option.colorHex)
        else
          BankBadge(
            colorHex: option.colorHex,
            initials: option.initials,
            size: 22,
          ),
        Flexible(
          child: Text(
            option.label,
            style: style.copyWith(color: colors.ink2),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// Miniatura do cartão, do tamanho do selo da conta.
class _CardMark extends StatelessWidget {
  const _CardMark({required this.colorHex});

  final String colorHex;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: 22,
        height: 15,
        decoration: BoxDecoration(
          color: colorFromHex(colorHex),
          borderRadius: BorderRadius.circular(3),
        ),
      ),
    );
  }
}
