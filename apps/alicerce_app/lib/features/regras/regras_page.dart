import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/navigation/destinations.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_sizes.dart';
import '../../app/theme/app_typography.dart';
import 'widgets/rule_form.dart';
import 'widgets/rules_content.dart';
import '../../app/theme/screen_size.dart';

/// Regras de categorização: "o que importar já chega com categoria?". Uma
/// regra liga um texto ("contém ifood") a uma categoria; a importação de
/// extratos as aplica a cada lançamento novo.
class RegrasPage extends StatelessWidget {
  const RegrasPage({super.key});

  /// Onde a tela fica; é uma subtela de Categorias.
  static const path = '/categorias/regras';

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
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => context.go(Destination.categorias.path),
                  icon: const Icon(LucideIcons.chevronLeft, size: 16),
                  label: const Text('Categorias'),
                ),
              ),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Text(
                      'Ao importar um extrato, cada lançamento novo ganha a '
                      'categoria da regra que combina com o texto dele. '
                      'Quando mais de uma combina, vale a mais específica: '
                      'texto igual, depois "começa com", depois "contém"; '
                      'se empatar, o texto maior. Ao categorizar um '
                      'lançamento e escolher "aplicar aos semelhantes", o '
                      'Alicerce cria uma regra "é igual a" sozinho.',
                      style: AppTypography.body().copyWith(color: colors.muted),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => showRuleForm(context),
                    icon: const Icon(LucideIcons.plus, size: 16),
                    label: const Text('Nova regra'),
                  ),
                ],
              ),
              const RulesContent(),
            ],
          ),
        ),
      ),
    );
  }
}
