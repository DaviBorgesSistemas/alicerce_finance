import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_sizes.dart';
import '../app/theme/app_typography.dart';

/// Abre um painel lateral de formulário, entrando pela direita (como os
/// formulários do protótipo). `Esc` ou clique fora fecham. Devolve o valor
/// passado a `Navigator.pop`.
Future<T?> showSidePanel<T>(
  BuildContext context, {
  required String title,
  required Widget body,
  List<Widget> actions = const [],
  double width = 460,
}) => showGeneralDialog<T>(
  context: context,
  barrierDismissible: true,
  barrierLabel: 'Fechar $title',
  barrierColor: context.colors.forest.withValues(alpha: 0.28),
  transitionDuration: const Duration(milliseconds: 200),
  pageBuilder: (context, _, _) =>
      SidePanel(title: title, actions: actions, width: width, child: body),
  transitionBuilder: (context, animation, _, child) => SlideTransition(
    position: Tween(
      begin: const Offset(1, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
    child: child,
  ),
);

/// O painel em si: título, botão de fechar, conteúdo rolável e rodapé com as
/// ações (ex.: "Cancelar" e "Salvar lançamento").
class SidePanel extends StatelessWidget {
  const SidePanel({
    super.key,
    required this.title,
    required this.child,
    this.actions = const [],
    this.width = 460,
  });

  final String title;
  final Widget child;
  final List<Widget> actions;
  final double width;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Align(
      alignment: Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.gap),
        child: Material(
          color: colors.surface,
          elevation: 0,
          borderRadius: BorderRadius.circular(AppSizes.radius + 4),
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            width: width,
            height: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 14, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: AppTypography.sectionTitle().copyWith(
                            color: colors.ink,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Fechar (Esc)',
                        icon: const Icon(LucideIcons.x, size: 20),
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: child,
                  ),
                ),
                if (actions.isNotEmpty) ...[
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 14, 24, 18),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      spacing: 10,
                      children: actions,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
