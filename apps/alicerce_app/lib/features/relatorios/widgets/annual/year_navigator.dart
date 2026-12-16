import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';

/// Setas ‹ › com o ano no meio ("2026"). As setas se desligam no primeiro e
/// no último ano da lista; leitores de tela ouvem o ano novo ao trocar.
class YearNavigator extends StatelessWidget {
  const YearNavigator({
    super.key,
    required this.year,
    required this.onPrevious,
    required this.onNext,
  });

  final int year;

  /// `null` desliga a seta (não há ano anterior).
  final VoidCallback? onPrevious;

  /// `null` desliga a seta (não há ano seguinte).
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 4,
    children: [
      IconButton(
        tooltip: 'Ano anterior',
        icon: const Icon(LucideIcons.chevronLeft),
        onPressed: onPrevious,
      ),
      ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 72),
        child: Semantics(
          header: true,
          liveRegion: true,
          child: Text(
            '$year',
            textAlign: TextAlign.center,
            style: AppTypography.sectionTitle().copyWith(
              color: context.colors.ink,
            ),
          ),
        ),
      ),
      IconButton(
        tooltip: 'Próximo ano',
        icon: const Icon(LucideIcons.chevronRight),
        onPressed: onNext,
      ),
    ],
  );
}
