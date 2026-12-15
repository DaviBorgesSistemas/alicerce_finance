import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../ui/category_bubble.dart';
import '../futuro_providers.dart';

/// O ícone do tipo do projeto (categoria da classificação Projetos). Sem
/// tipo, ou enquanto as categorias carregam, mostra uma estrela neutra.
class ProjectTypeBubble extends ConsumerWidget {
  const ProjectTypeBubble({
    super.key,
    required this.categoryId,
    this.size = 32,
  });

  final String? categoryId;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = ref.watch(projectTypeOptionsProvider)[categoryId];
    if (type != null) return CategoryBubble(category: type, size: size);

    final colors = context.colors;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colors.surface3,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Icon(LucideIcons.star, size: size * 0.53, color: colors.muted),
    );
  }
}
