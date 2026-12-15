import 'package:material_ui/material_ui.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_sizes.dart';
import '../app/theme/app_typography.dart';

/// Faixa de destaque com um ícone em bolha, uma frase e, se houver, uma ação
/// ao lado (o `.callout` do protótipo). Para informar, não para alertar:
/// erro e atenção usam `NoticeBanner`.
class Callout extends StatelessWidget {
  const Callout({
    super.key,
    required this.icon,
    required this.accent,
    required this.message,
    this.trailing,
  });

  final IconData icon;

  /// Cor do ícone e da bolha.
  final Color accent;

  /// A frase, com trechos em destaque (valores em negrito).
  final InlineSpan message;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.line),
        borderRadius: BorderRadius.circular(AppSizes.radius),
      ),
      child: Row(
        spacing: 14,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: accent),
          ),
          Expanded(
            child: Text.rich(
              message,
              style: AppTypography.body().copyWith(color: colors.ink2),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
