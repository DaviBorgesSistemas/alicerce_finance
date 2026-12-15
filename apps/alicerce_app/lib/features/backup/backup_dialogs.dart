import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../ui/format/formatters.dart';

/// O que ficou de fora ao converter o backup do protótipo, para o usuário
/// saber antes de confirmar.
final class PrototypeImportNotes {
  const PrototypeImportNotes({
    required this.notCarriedOver,
    required this.skippedTransactionCount,
  });

  /// Partes do protótipo sem tela no app, que não entram (ex.: "Projetos").
  final List<String> notCarriedOver;

  /// Lançamentos do arquivo que não puderam ser convertidos.
  final int skippedTransactionCount;

  bool get isEmpty => notCarriedOver.isEmpty && skippedTransactionCount == 0;
}

/// Confirma a restauração mostrando o que há no arquivo. É irreversível,
/// então pede confirmação em vez de oferecer "Desfazer". Devolve `true` se o
/// usuário confirmar.
///
/// [prototypeNotes] só existe para o backup do protótipo: acrescenta o que
/// não será trazido.
Future<bool> confirmRestoreDialog(
  BuildContext context,
  BackupPreview preview, {
  PrototypeImportNotes? prototypeNotes,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Restaurar este backup?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Text(_summaryText(preview, isFromPrototype: prototypeNotes != null)),
          if (prototypeNotes != null && !prototypeNotes.isEmpty)
            Text(_prototypeNotesText(prototypeNotes)),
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

String _prototypeNotesText(PrototypeImportNotes notes) {
  final parts = [
    if (notes.notCarriedOver.isNotEmpty)
      'Não entram, porque o app ainda não tem essas telas: '
          '${notes.notCarriedOver.join(', ')}.',
    if (notes.skippedTransactionCount > 0)
      '${Formatters.count(notes.skippedTransactionCount, 'lançamento ficou', 'lançamentos ficaram')} '
          'de fora por ter valor zero, data inválida ou conta que não existe.',
  ];
  return parts.join(' ');
}

String _summaryText(BackupPreview preview, {required bool isFromPrototype}) {
  final origin = isFromPrototype
      ? 'Backup do protótipo da família ${preview.householdName}'
      : 'Backup da família ${preview.householdName}, de '
            '${Formatters.date(preview.exportedAt.toLocal())}';
  return '$origin: '
      '${Formatters.count(preview.transactionCount, 'lançamento', 'lançamentos')}, '
      '${Formatters.count(preview.accountCount, 'conta', 'contas')} e '
      '${Formatters.count(preview.cardCount, 'cartão', 'cartões')}.';
}
