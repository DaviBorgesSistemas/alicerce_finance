import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_sizes.dart';
import '../../app/theme/app_typography.dart';
import '../regras/regras_page.dart';
import 'widgets/categories_content.dart';
import 'widgets/group_form.dart';
import '../../app/theme/screen_size.dart';

/// Categorias: "como os lançamentos são organizados?". Cada classificação
/// agrupa categorias, que podem ter subcategorias; a família cria, edita,
/// reordena e arquiva (ADR 0013).
class CategoriasPage extends StatelessWidget {
  const CategoriasPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        context.pagePadding,
        4,
        context.pagePadding,
        48,
      ),
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.contentMaxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSizes.gridGap,
            children: [
              Wrap(
                spacing: 16,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Text(
                      'As classificações agrupam as categorias no plano e nos '
                      'relatórios. Lançamentos na classificação neutra '
                      '(faturas, transferências entre contas e resgates) não '
                      'entram em entradas e saídas. Arquivar uma categoria a '
                      'tira da lista de escolha, mas os lançamentos '
                      'continuam nela.',
                      style: AppTypography.body().copyWith(color: colors.muted),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => showGroupForm(context),
                    icon: const Icon(LucideIcons.plus, size: 16),
                    label: const Text('Nova classificação'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => context.go(RegrasPage.path),
                    icon: const Icon(LucideIcons.wandSparkles, size: 16),
                    label: const Text('Regras de categorização'),
                  ),
                ],
              ),
              const CategoriesContent(),
            ],
          ),
        ),
      ),
    );
  }
}
