import 'package:material_ui/material_ui.dart';

/// Título à esquerda e ações à direita. Quando não cabem na mesma linha
/// (celular), as ações descem para a linha de baixo, em vez de estourar a
/// largura.
class TitleWithActions extends StatelessWidget {
  const TitleWithActions({
    super.key,
    required this.title,
    required this.actions,
    this.spacing = 10,
  });

  final Widget title;
  final List<Widget> actions;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    if (actions.isEmpty) return title;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: spacing,
      runSpacing: 8,
      children: [
        title,
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: spacing,
          runSpacing: 8,
          children: actions,
        ),
      ],
    );
  }
}
