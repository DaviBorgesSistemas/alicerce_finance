import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme/app_colors.dart';

/// Barra de quanto já foi gasto, com um traço vertical marcando a meta
/// (`.pbar` com `.pbar-marker` no protótipo).
///
/// A escala vai até o maior entre gasto, meta e média, para os três caberem.
/// Passou da meta: a barra fica vermelha. Quem usa deve dizer o mesmo em
/// texto, porque a cor sozinha não basta.
class GoalProgressBar extends StatelessWidget {
  const GoalProgressBar({
    super.key,
    required this.spent,
    required this.goal,
    required this.scaleMax,
    required this.color,
  });

  final Money spent;

  /// Meta; zero = sem marcador.
  final Money goal;
  final Money scaleMax;

  /// Cor da classificação da categoria.
  final Color color;

  static const _height = 8.0;
  static const _markerWidth = 3.0;
  static const _markerHeight = 16.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isOver = goal.isPositive && spent > goal;
    final fillFraction = _fractionOf(spent);
    final markerFraction = goal.isPositive ? _fractionOf(goal) : null;

    return ExcludeSemantics(
      child: SizedBox(
        height: _markerHeight,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return Stack(
              alignment: Alignment.centerLeft,
              children: [
                Container(
                  height: _height,
                  decoration: BoxDecoration(
                    color: colors.surface3,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                Container(
                  height: _height,
                  width: width * fillFraction,
                  decoration: BoxDecoration(
                    color: isOver ? colors.negative : color,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                if (markerFraction != null)
                  Positioned(
                    left: (width * markerFraction - _markerWidth / 2).clamp(
                      0,
                      width - _markerWidth,
                    ),
                    child: Container(
                      width: _markerWidth,
                      height: _markerHeight,
                      decoration: BoxDecoration(
                        color: colors.ink,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  double _fractionOf(Money value) {
    if (!scaleMax.isPositive) return 0;
    return (value.cents / scaleMax.cents).clamp(0.0, 1.0);
  }
}
