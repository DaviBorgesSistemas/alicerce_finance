import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_typography.dart';

/// Erro ao carregar uma parte da tela: o que houve, em linguagem simples, e
/// o botão para tentar de novo.
class LoadError extends StatelessWidget {
  const LoadError({super.key, required this.message, required this.onRetry});

  /// Ex.: "Não foi possível carregar as contas."
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      child: Column(
        spacing: 12,
        children: [
          Icon(LucideIcons.circleAlert, color: colors.negative, size: 28),
          Text(
            '$message Tente de novo; se continuar, reinicie o Alicerce.',
            textAlign: TextAlign.center,
            style: AppTypography.body().copyWith(color: colors.ink2),
          ),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(LucideIcons.refreshCw, size: 16),
            label: const Text('Tentar de novo'),
          ),
        ],
      ),
    );
  }
}
