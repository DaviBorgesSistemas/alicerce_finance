import 'package:material_ui/material_ui.dart';

/// Pergunta o nome da tag a acrescentar. Devolve o texto digitado, ou
/// `null` se cancelar.
Future<String?> showTagDialog(BuildContext context, {required String title}) =>
    showDialog<String>(context: context, builder: (_) => _TagDialog(title));

class _TagDialog extends StatefulWidget {
  const _TagDialog(this.title);

  final String title;

  @override
  State<_TagDialog> createState() => _TagDialogState();
}

class _TagDialogState extends State<_TagDialog> {
  final _tag = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _tag.dispose();
    super.dispose();
  }

  void _submit() {
    final tag = _tag.text.trim();
    if (tag.isEmpty) {
      setState(() => _error = 'Digite o nome da tag.');
      return;
    }
    Navigator.of(context).pop(tag);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 360,
        child: TextField(
          controller: _tag,
          autofocus: true,
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            labelText: 'Tag',
            hintText: 'Ex.: Férias, Reembolso, 13º',
            errorText: _error,
          ),
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Adicionar tag')),
      ],
    );
  }
}
