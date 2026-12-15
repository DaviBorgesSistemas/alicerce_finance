import 'package:material_ui/material_ui.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_sizes.dart';
import '../app/theme/app_typography.dart';

/// Faixa de aviso com ícone, para mensagens de erro ou de atenção. A
/// [action] fica ao lado da mensagem (ação próxima do problema, ex.:
/// "Filtrar" ao lado de "3 lançamentos sem categoria").
class NoticeBanner extends StatelessWidget {
  const NoticeBanner({
    super.key,
    required this.message,
    required this.icon,
    this.isError = false,
    this.action,
  });

  final String message;
  final IconData icon;
  final bool isError;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final accent = isError ? colors.negative : colors.warning;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.08),
          border: Border.all(color: accent.withValues(alpha: 0.3)),
          borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        ),
        child: Row(
          crossAxisAlignment: action == null
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          spacing: 10,
          children: [
            Icon(icon, size: 18, color: accent),
            Expanded(
              child: Text(
                message,
                style: AppTypography.small(
                  weight: FontWeight.w600,
                ).copyWith(color: colors.ink2),
              ),
            ),
            ?action,
          ],
        ),
      ),
    );
  }
}
