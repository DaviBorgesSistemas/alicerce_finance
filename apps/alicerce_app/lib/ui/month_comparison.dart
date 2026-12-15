import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../app/theme/app_colors.dart';
import 'format/formatters.dart';

/// "R$ 120,00 a mais que novembro", com seta e cor: verde quando a mudança
/// é boa (mais entrada, menos saída), vermelho quando é ruim.
class MonthComparison extends StatelessWidget {
  const MonthComparison({
    super.key,
    required this.current,
    required this.previous,
    required this.previousMonthName,
    required this.isIncreaseGood,
  });

  final Money current;
  final Money previous;
  final String previousMonthName;
  final bool isIncreaseGood;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final difference = current - previous;
    if (difference.isZero) return Text('Igual a $previousMonthName');

    final isIncrease = difference.isPositive;
    final isGood = isIncrease == isIncreaseGood;
    final color = isGood ? colors.positive : colors.negative;
    return Row(
      spacing: 4,
      children: [
        Icon(
          isIncrease ? LucideIcons.trendingUp : LucideIcons.trendingDown,
          size: 15,
          color: color,
        ),
        Flexible(
          child: Text(
            '${Formatters.money(difference.abs())} '
            '${isIncrease ? 'a mais' : 'a menos'} que $previousMonthName',
            style: TextStyle(color: color),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
