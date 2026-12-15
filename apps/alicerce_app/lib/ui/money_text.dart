import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_typography.dart';
import 'format/formatters.dart';

/// Como o valor é colorido.
enum MoneyTone {
  /// Cor do texto ao redor.
  neutral,

  /// Verde se positivo, vermelho se negativo (entradas e saídas).
  signed,
}

/// Valor em reais no desenho do protótipo (`.amt`): "R$" pequeno no alto,
/// reais em destaque e centavos menores. Leitores de tela recebem o valor
/// completo ("-R$ 1.234,56").
class MoneyText extends StatelessWidget {
  const MoneyText(
    this.value, {
    super.key,
    this.size = 14,
    this.weight = FontWeight.w600,
    this.tone = MoneyTone.neutral,
    this.color,
  });

  final Money value;
  final double size;
  final FontWeight weight;
  final MoneyTone tone;

  /// Força uma cor (ex.: branco sobre fundo escuro). Tem prioridade sobre
  /// [tone].
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final parts = Formatters.moneyParts(value);
    final mainColor =
        color ?? _toneColor(colors) ?? DefaultTextStyle.of(context).style.color;
    final secondaryColor = color?.withValues(alpha: 0.6) ?? colors.muted;
    final main = AppTypography.number(
      size: size,
      weight: weight,
    ).copyWith(color: mainColor);

    return Semantics(
      label: Formatters.money(value),
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          style: main,
          children: [
            if (parts.sign.isNotEmpty) TextSpan(text: parts.sign),
            WidgetSpan(
              alignment: PlaceholderAlignment.top,
              child: Padding(
                padding: EdgeInsets.only(right: size * 0.22, top: size * 0.12),
                child: Text(
                  r'R$',
                  style: main.copyWith(
                    fontSize: size * 0.5,
                    color: secondaryColor,
                  ),
                ),
              ),
            ),
            TextSpan(text: parts.reais),
            TextSpan(
              text: ',${parts.cents}',
              style: main.copyWith(
                fontSize: size * 0.58,
                color: secondaryColor,
              ),
            ),
          ],
        ),
        maxLines: 1,
        softWrap: false,
      ),
    );
  }

  Color? _toneColor(AppColors colors) => switch (tone) {
    MoneyTone.neutral => null,
    MoneyTone.signed when value.isNegative => colors.negative,
    MoneyTone.signed when value.isPositive => colors.positive,
    MoneyTone.signed => null,
  };
}
