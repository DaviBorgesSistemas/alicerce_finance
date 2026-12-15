import 'package:material_ui/material_ui.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_sizes.dart';
import '../app/theme/app_typography.dart';

/// Cartão branco do protótipo (`.card`): borda fina, raio 18 e sombra leve.
///
/// Com [title], ganha cabeçalho; [trailing] fica à direita do título
/// (ex.: um link "Ver tudo").
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.title,
    this.trailing,
    this.padding = const EdgeInsets.all(22),
  });

  final Widget child;
  final String? title;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final title = this.title;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.line),
        borderRadius: BorderRadius.circular(AppSizes.radius),
        boxShadow: AppShadows.card,
      ),
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (title != null) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: AppTypography.cardTitle().copyWith(
                        color: colors.ink,
                      ),
                    ),
                  ),
                  ?trailing,
                ],
              ),
              const SizedBox(height: 14),
            ],
            child,
          ],
        ),
      ),
    );
  }
}
