import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../features/lancamentos/widgets/entry_panel.dart';
import '../navigation/destinations.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Telas que ficam na barra inferior do celular; as outras ficam na gaveta
/// aberta pelo botão "Mais".
const _tabDestinations = [
  Destination.inicio,
  Destination.lancamentos,
  Destination.plano,
];

/// Barra inferior do celular: Início, Lançamentos, botão de novo lançamento
/// no meio, Plano e "Mais" (abre a gaveta com todas as telas).
class AppTabBar extends StatelessWidget {
  const AppTabBar({super.key, required this.current});

  final Destination? current;

  static const _barHeight = 64.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isOtherScreen = !_tabDestinations.contains(current);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.line)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: _barHeight,
          child: Row(
            children: [
              _TabButton(
                destination: Destination.inicio,
                label: 'Início',
                isActive: current == Destination.inicio,
              ),
              _TabButton(
                destination: Destination.lancamentos,
                label: 'Lançam.',
                isActive: current == Destination.lancamentos,
              ),
              const Expanded(child: _NewTransactionButton()),
              _TabButton(
                destination: Destination.plano,
                label: 'Plano',
                isActive: current == Destination.plano,
              ),
              _MoreButton(isActive: isOtherScreen),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.destination,
    required this.label,
    required this.isActive,
  });

  final Destination destination;
  final String label;
  final bool isActive;

  @override
  Widget build(BuildContext context) => Expanded(
    child: _TabItem(
      icon: destination.icon,
      label: label,
      semanticLabel: destination.label,
      isActive: isActive,
      onPressed: () => context.go(destination.path),
    ),
  );
}

class _MoreButton extends StatelessWidget {
  const _MoreButton({required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) => Expanded(
    child: _TabItem(
      icon: LucideIcons.menu,
      label: 'Mais',
      semanticLabel: 'Mais telas',
      isActive: isActive,
      onPressed: () => Scaffold.of(context).openDrawer(),
    ),
  );
}

/// Ícone com a "pílula" lima quando a tela está ativa, e o nome embaixo.
class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.icon,
    required this.label,
    required this.semanticLabel,
    required this.isActive,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final String semanticLabel;
  final bool isActive;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = isActive ? colors.forest : colors.muted;
    return Semantics(
      button: true,
      selected: isActive,
      label: semanticLabel,
      excludeSemantics: true,
      child: InkWell(
        onTap: onPressed,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 3,
          children: [
            Container(
              width: 40,
              height: 26,
              decoration: BoxDecoration(
                color: isActive ? colors.limeSoft : Colors.transparent,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Icon(
                icon,
                size: 19,
                color: isActive ? colors.forest3 : colors.muted,
              ),
            ),
            Text(
              label,
              maxLines: 1,
              style: AppTypography.small(
                weight: FontWeight.w700,
              ).copyWith(fontSize: 11, color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _NewTransactionButton extends StatelessWidget {
  const _NewTransactionButton();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Center(
      child: Tooltip(
        message: 'Novo lançamento',
        child: Semantics(
          button: true,
          label: 'Novo lançamento',
          excludeSemantics: true,
          child: Material(
            color: colors.forest,
            shape: const CircleBorder(),
            elevation: 3,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => showNewEntryPanel(context).ignore(),
              child: SizedBox(
                width: 52,
                height: 52,
                child: Icon(LucideIcons.plus, color: colors.lime, size: 24),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
