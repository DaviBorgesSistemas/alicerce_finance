import 'package:material_ui/material_ui.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_typography.dart';

/// Estado vazio (`.empty` do protótipo): explica o que aparece ali e
/// oferece a primeira ação.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String message;

  /// Ex.: botão "Cadastrar conta".
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
      child: Column(
        spacing: 12,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: colors.surface2,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.line2),
            ),
            child: Icon(icon, color: colors.forest3, size: 26),
          ),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTypography.body().copyWith(
              fontSize: 15,
              color: colors.ink2,
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}
