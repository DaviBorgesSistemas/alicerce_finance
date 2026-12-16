import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/format/formatters.dart';

/// Peças das tabelas da tela Relatórios (`.tbl` do protótipo): a faixa do
/// cabeçalho, os títulos e os valores alinhados à direita em fonte tabular.

/// Espaço lateral das linhas e do cabeçalho.
const reportTablePadding = EdgeInsets.symmetric(horizontal: 18);

/// Faixa cinza do cabeçalho, com linha em cima e embaixo.
class ReportTableHeader extends StatelessWidget {
  const ReportTableHeader({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: reportTablePadding.add(const EdgeInsets.symmetric(vertical: 9)),
      decoration: BoxDecoration(
        color: colors.surface2,
        border: Border.symmetric(horizontal: BorderSide(color: colors.line)),
      ),
      child: Row(children: children),
    );
  }
}

/// Título de coluna; os de números ficam à direita. [tooltip] explica a
/// coluna quando o título é curto demais.
class ReportColumnTitle extends StatelessWidget {
  const ReportColumnTitle(
    this.label, {
    super.key,
    this.isNumeric = false,
    this.tooltip,
  });

  final String label;
  final bool isNumeric;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      label,
      textAlign: isNumeric ? TextAlign.end : TextAlign.start,
      overflow: TextOverflow.ellipsis,
      style: AppTypography.small(
        weight: FontWeight.w700,
      ).copyWith(color: context.colors.muted),
    );
    final tooltip = this.tooltip;
    return tooltip == null ? text : Tooltip(message: tooltip, child: text);
  }
}

/// Valor arredondado ao real, à direita. Negativo em vermelho e com o
/// sinal de menos (a cor nunca vai sozinha); [isSigned] pinta o positivo
/// de verde (resultado do mês). Zero aparece como "—", que pesa menos.
class ReportAmount extends StatelessWidget {
  const ReportAmount(
    this.value, {
    super.key,
    this.isSigned = false,
    this.isBold = false,
    this.showsSymbol = true,
    this.isRounded = true,
  });

  final Money value;
  final bool isSigned;
  final bool isBold;

  /// Sem o "R$" nas colunas de meses, onde não cabe.
  final bool showsSymbol;

  /// Arredondado ao real (padrão); `false` mostra os centavos, para os
  /// números que a declaração do imposto de renda pede.
  final bool isRounded;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = value.isZero
        ? colors.faint
        : value.isNegative
        ? colors.negative
        : isSigned
        ? colors.positive
        : colors.ink;
    return Text(
      _text,
      textAlign: TextAlign.end,
      maxLines: 1,
      overflow: TextOverflow.visible,
      softWrap: false,
      semanticsLabel: value.isZero ? Formatters.money(value) : null,
      style: AppTypography.number(
        size: 13,
        weight: isBold ? FontWeight.w700 : FontWeight.w500,
      ).copyWith(color: color),
    );
  }

  String get _text {
    if (value.isZero) return '—';
    final text = isRounded
        ? Formatters.moneyRounded(value)
        : Formatters.money(value);
    return showsSymbol ? text : text.replaceFirst(r'R$ ', '');
  }
}
