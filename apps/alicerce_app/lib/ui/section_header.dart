import 'package:material_ui/material_ui.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_typography.dart';
import 'title_with_actions.dart';

/// Título de seção da página (`.section-title` do protótipo), com ações à
/// direita (ex.: botão de adicionar).
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.actions = const [],
  });

  final String title;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TitleWithActions(
        title: Semantics(
          header: true,
          child: Text(
            title,
            style: AppTypography.sectionTitle().copyWith(
              color: context.colors.ink,
            ),
          ),
        ),
        actions: actions,
      ),
    );
  }
}
