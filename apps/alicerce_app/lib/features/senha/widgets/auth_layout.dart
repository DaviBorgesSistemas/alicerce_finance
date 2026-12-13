import 'package:flutter/material.dart';

import '../../../app/shell/brand_mark.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_sizes.dart';
import '../../../app/theme/app_typography.dart';

/// Moldura das telas antes do app abrir (senha e cadastro da família):
/// marca no alto e um cartão central com título, explicação e conteúdo.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.title,
    required this.description,
    required this.child,
    this.width = 440,
  });

  final String title;
  final String description;
  final Widget child;
  final double width;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.pagePadding),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: width),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: BrandLogo(nameColor: colors.forest)),
                const SizedBox(height: 28),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.surface,
                    border: Border.all(color: colors.line),
                    borderRadius: BorderRadius.circular(AppSizes.radius + 4),
                    boxShadow: AppShadows.raised,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            title,
                            style: AppTypography.pageTitle().copyWith(
                              color: colors.ink,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          description,
                          style: AppTypography.body().copyWith(
                            color: colors.muted,
                          ),
                        ),
                        const SizedBox(height: 24),
                        child,
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Faixa de aviso com ícone, para mensagens de erro ou de atenção nas telas
/// de senha.
class NoticeBanner extends StatelessWidget {
  const NoticeBanner({
    super.key,
    required this.message,
    required this.icon,
    this.isError = false,
  });

  final String message;
  final IconData icon;
  final bool isError;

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
          crossAxisAlignment: CrossAxisAlignment.start,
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
          ],
        ),
      ),
    );
  }
}
