import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter/material.dart';

import '../../ui/format/formatters.dart';

/// Confirma a restauração mostrando o que há no arquivo. É irreversível,
/// então pede confirmação em vez de oferecer "Desfazer". Devolve `true` se o
/// usuário confirmar.
Future<bool> confirmRestoreDialog(
  BuildContext context,
  BackupPreview preview,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Restaurar este backup?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Text(
            'Backup da família ${preview.householdName}, de '
            '${Formatters.date(preview.exportedAt.toLocal())}: '
            '${Formatters.count(preview.transactionCount, 'lançamento', 'lançamentos')}, '
            '${Formatters.count(preview.accountCount, 'conta', 'contas')} e '
            '${Formatters.count(preview.cardCount, 'cartão', 'cartões')}.',
          ),
          const Text(
            'Isso substitui todos os dados que estão neste computador agora '
            'e não dá para desfazer. Se não tiver certeza, cancele e exporte '
            'um backup dos dados atuais primeiro.',
          ),
        ],
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Substituir meus dados'),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// Avisa onde o arquivo foi salvo. O backup não é criptografado, então o
/// aviso de guardá-lo com cuidado aparece junto.
Future<void> showFileSavedDialog(
  BuildContext context, {
  required String title,
  required String path,
  String? warning,
}) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    title: Text(title),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [SelectableText(path), if (warning != null) Text(warning)],
    ),
    actions: [
      FilledButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Entendi'),
      ),
    ],
  ),
);
