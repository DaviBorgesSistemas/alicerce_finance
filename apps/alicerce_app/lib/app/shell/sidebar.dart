import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../navigation/destinations.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_typography.dart';
import 'brand_mark.dart';

/// Menu lateral verde-floresta. Em janelas estreitas ([isCompact]) mostra
/// só os ícones, com o nome no tooltip.
class Sidebar extends StatelessWidget {
  const Sidebar({super.key, required this.current, required this.isCompact});

  final Destination? current;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: isCompact ? AppSizes.sidebarCompactWidth : AppSizes.sidebarWidth,
      margin: const EdgeInsets.fromLTRB(
        AppSizes.gap,
        AppSizes.gap,
        0,
        AppSizes.gap,
      ),
      padding: const EdgeInsets.only(top: 24, bottom: 18),
      decoration: BoxDecoration(
        color: colors.forest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(isCompact ? 0 : 22, 0, 0, 28),
            child: Align(
              alignment: isCompact ? Alignment.center : Alignment.centerLeft,
              child: isCompact ? const BrandMark() : const BrandLogo(),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: _MenuSectionList(
                section: MenuSection.main,
                current: current,
                isCompact: isCompact,
              ),
            ),
          ),
          Container(
            margin: const EdgeInsets.only(top: 18),
            padding: const EdgeInsets.only(top: 18),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
              ),
            ),
            child: _MenuSectionList(
              section: MenuSection.general,
              current: current,
              isCompact: isCompact,
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuSectionList extends StatelessWidget {
  const _MenuSectionList({
    required this.section,
    required this.current,
    required this.isCompact,
  });

  final MenuSection section;
  final Destination? current;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 2,
      children: [
        if (!isCompact)
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
            child: Text(
              section.label.toUpperCase(),
              style: AppTypography.overline().copyWith(
                color: Colors.white.withValues(alpha: 0.4),
              ),
            ),
          ),
        for (final destination in Destination.values)
          if (destination.section == section)
            _MenuItem(
              destination: destination,
              isActive: destination == current,
              isCompact: isCompact,
            ),
      ],
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.destination,
    required this.isActive,
    required this.isCompact,
  });

  final Destination destination;
  final bool isActive;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textColor = isActive
        ? Colors.white
        : Colors.white.withValues(alpha: 0.7);
    final item = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Material(
        color: isActive
            ? colors.lime.withValues(alpha: 0.13)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
          hoverColor: Colors.white.withValues(alpha: 0.06),
          focusColor: Colors.white.withValues(alpha: 0.12),
          onTap: () => context.go(destination.path),
          child: Semantics(
            selected: isActive,
            button: true,
            label: destination.label,
            excludeSemantics: true,
            child: Container(
              height: 42,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: isCompact ? Alignment.center : Alignment.centerLeft,
              child: Row(
                mainAxisSize: isCompact ? MainAxisSize.min : MainAxisSize.max,
                children: [
                  Icon(
                    destination.icon,
                    size: 19,
                    color: isActive ? colors.lime : textColor,
                  ),
                  if (!isCompact) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        destination.label,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.body(
                          weight: FontWeight.w600,
                        ).copyWith(fontSize: 13.5, color: textColor),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return Stack(
      children: [
        isCompact ? Tooltip(message: destination.label, child: item) : item,
        if (isActive)
          Positioned(
            left: 0,
            top: 8,
            bottom: 8,
            child: Container(
              width: 4,
              decoration: BoxDecoration(
                color: colors.lime,
                borderRadius: const BorderRadius.horizontal(
                  right: Radius.circular(4),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
