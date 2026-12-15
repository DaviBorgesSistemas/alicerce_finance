import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../app/theme/app_colors.dart';
import 'category_icons.dart';
import 'category_picker.dart';

/// Ícone da categoria num quadrado na cor da classificação (`.cat-bubble`
/// do protótipo). Sem categoria, um "?" tracejado chama a atenção.
class CategoryBubble extends StatelessWidget {
  const CategoryBubble({super.key, required this.category, this.size = 32});

  /// `null` = sem categoria.
  final CategoryOption? category;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final category = this.category;
    final color = category?.groupColor ?? colors.warning;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: category == null ? 0.08 : 0.14),
        borderRadius: BorderRadius.circular(size * 0.28),
        border: category == null
            ? Border.all(color: color.withValues(alpha: 0.5))
            : null,
      ),
      child: Icon(
        category == null
            ? LucideIcons.circleQuestionMark
            : categoryIcon(category.iconName),
        size: size * 0.53,
        color: color,
      ),
    );
  }
}
