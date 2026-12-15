import 'package:material_ui/material_ui.dart';

import '../../../ui/format/formatters.dart';

/// Pergunta se a categoria escolhida vale também para os [count] outros
/// lançamentos sem categoria parecidos. Devolve `true` se o usuário aceitar.
Future<bool> showApplyToSimilarDialog(
  BuildContext context, {
  required int count,
  required String categoryName,
}) async {
  final accepted = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Aplicar aos semelhantes?'),
      content: SizedBox(
        width: 360,
        child: Text(
          'Existem mais ${Formatters.count(count, 'lançamento', 'lançamentos')} '
          'sem categoria parecidos com este. '
          'Classificar todos como $categoryName?',
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Agora não'),
        ),
        FilledButton(
          autofocus: true,
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text('Aplicar a $count'),
        ),
      ],
    ),
  );
  return accepted ?? false;
}
