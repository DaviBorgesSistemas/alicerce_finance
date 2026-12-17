import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_sizes.dart';
import '../app/theme/app_typography.dart';
import '../app/theme/screen_size.dart';

/// Abre um painel lateral de formulário, entrando pela direita (como os
/// formulários do protótipo). No celular vira uma folha que sobe de baixo,
/// ocupando a largura toda. `Esc` ou clique fora fecham. Devolve o valor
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
      begin: context.screenSize.isMobile
          ? const Offset(0, 1)
          : const Offset(1, 0),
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
    final isSheet = context.screenSize.isMobile;
    final screen = MediaQuery.of(context);
    final panel = Material(
      color: context.colors.surface,
      elevation: 0,
      borderRadius: isSheet
          ? const BorderRadius.vertical(top: Radius.circular(22))
          : BorderRadius.circular(AppSizes.radius + 4),
      clipBehavior: Clip.antiAlias,
      child: _PanelContent(
        title: title,
        actions: actions,
        isSheet: isSheet,
        child: child,
      ),
    );

    if (isSheet) {
      // A folha sobe acima do teclado e deixa uma fresta no topo da tela.
      return Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: EdgeInsets.only(top: screen.padding.top + 20),
          child: AnimatedPadding(
            duration: const Duration(milliseconds: 100),
            padding: EdgeInsets.only(bottom: screen.viewInsets.bottom),
            child: panel,
          ),
        ),
      );
    }
    return Align(
      alignment: Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.gap),
        child: SizedBox(
          width: min(width, screen.size.width - 2 * AppSizes.gap),
          height: double.infinity,
          child: panel,
        ),
      ),
    );
  }
}

class _PanelContent extends StatelessWidget {
  const _PanelContent({
    required this.title,
    required this.child,
    required this.actions,
    required this.isSheet,
  });

  final String title;
  final Widget child;
  final List<Widget> actions;
  final bool isSheet;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final horizontalPadding = isSheet ? 18.0 : 24.0;
    final bottomInset = isSheet ? MediaQuery.paddingOf(context).bottom : 0.0;
    return Column(
      mainAxisSize: isSheet ? MainAxisSize.min : MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(horizontalPadding, 20, 14, 12),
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
        Flexible(
          fit: isSheet ? FlexFit.loose : FlexFit.tight,
          child: SingleChildScrollView(
            padding: EdgeInsets.all(horizontalPadding),
            child: child,
          ),
        ),
        if (actions.isNotEmpty) ...[
          const Divider(),
          Padding(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              14,
              horizontalPadding,
              18 + bottomInset,
            ),
            // No celular os botões quebram de linha em vez de estourar a largura.
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 10,
              runSpacing: 10,
              children: actions,
            ),
          ),
        ],
      ],
    );
  }
}
