import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_typography.dart';
import '../app/theme/screen_size.dart';
import 'format/formatters.dart';

/// Setas ‹ › com o mês no meio ("Dezembro de 2026"), usadas em
/// Lançamentos e na Agenda. Leitores de tela ouvem o mês novo ao trocar.
class MonthNavigator extends StatelessWidget {
  const MonthNavigator({
    super.key,
    required this.month,
    required this.onPrevious,
    required this.onNext,
  });

  final Month month;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        IconButton(
          tooltip: 'Mês anterior',
          icon: const Icon(LucideIcons.chevronLeft),
          onPressed: onPrevious,
        ),
        // A largura mínima evita que as setas pulem quando o nome do mês muda;
        // no celular não há espaço para ela.
        Flexible(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: context.screenSize.isMobile ? 0 : 180,
            ),
            child: Semantics(
              header: true,
              liveRegion: true,
              child: Text(
                Formatters.monthTitle(month),
                textAlign: TextAlign.center,
                style: AppTypography.sectionTitle().copyWith(
                  color: context.colors.ink,
                ),
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Próximo mês',
          icon: const Icon(LucideIcons.chevronRight),
          onPressed: onNext,
        ),
      ],
    );
  }
}
