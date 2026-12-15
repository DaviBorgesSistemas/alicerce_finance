import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_sizes.dart';
import '../../../app/theme/app_typography.dart';

/// Um controle deslizante com o rótulo e o valor atual na mesma linha.
///
/// Trabalha em números inteiros na unidade do controle (anos, reais, pontos-
/// base); quem usa converte para o plano. As setas do teclado andam um
/// [step] por vez. Se o valor salvo está fora da faixa, a faixa cresce para
/// incluí-lo, em vez de o controle mostrar um valor que não é o do plano.
class RetirementSlider extends StatelessWidget {
  const RetirementSlider({
    super.key,
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.step,
    required this.onChanged,
  });

  final String label;

  /// O valor já formatado: "65 anos", "R$ 8.000,00", "4,5%".
  final String valueLabel;
  final int value;
  final int min;
  final int max;
  final int step;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final lowest = value < min ? value : min;
    final highest = value > max ? value : max;
    final divisions = ((highest - lowest) / step).ceil();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                label,
                style: AppTypography.small().copyWith(color: colors.ink2),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              valueLabel,
              style: AppTypography.number(
                size: 13,
                weight: FontWeight.w600,
              ).copyWith(color: colors.ink),
            ),
          ],
        ),
        SizedBox(
          height: AppSizes.minimumTapTarget,
          child: Semantics(
            label: label,
            child: Slider(
              value: value.toDouble(),
              min: lowest.toDouble(),
              max: highest.toDouble(),
              divisions: divisions < 1 ? null : divisions,
              semanticFormatterCallback: (_) => valueLabel,
              onChanged: (newValue) => onChanged(newValue.round()),
            ),
          ),
        ),
      ],
    );
  }
}
