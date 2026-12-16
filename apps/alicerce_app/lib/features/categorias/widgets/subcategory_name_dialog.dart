import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

/// Pergunta o nome de uma subcategoria nova ou o novo nome de uma que já
/// existe. [onSave] grava e devolve a mensagem de erro, ou `null` se deu
/// certo; enquanto houver erro, a janela continua aberta.
Future<void> showSubcategoryNameDialog(
  BuildContext context, {
  required String title,
  required Future<String?> Function(String name) onSave,
  String initialName = '',
}) => showDialog<void>(
  context: context,
  builder: (_) => _SubcategoryNameDialog(
    title: title,
    initialName: initialName,
    onSave: onSave,
  ),
);

class _SubcategoryNameDialog extends StatefulWidget {
  const _SubcategoryNameDialog({
    required this.title,
    required this.initialName,
    required this.onSave,
  });

  final String title;
  final String initialName;
  final Future<String?> Function(String name) onSave;

  @override
  State<_SubcategoryNameDialog> createState() => _SubcategoryNameDialogState();
}

class _SubcategoryNameDialogState extends State<_SubcategoryNameDialog> {
  late final _name = TextEditingController(text: widget.initialName);
  String? _error;
  bool _isSaving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final problem = SubcategoryDraft(name: _name.text).problem;
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _isSaving = true;
      _error = null;
    });
    final error = await widget.onSave(_name.text);
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _isSaving = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 360,
        child: TextField(
          controller: _name,
          autofocus: true,
          enabled: !_isSaving,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: 'Nome da subcategoria',
            hintText: 'Ex.: Água',
            errorText: _error,
          ),
          onSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _submit,
          child: Text(_isSaving ? 'Salvando…' : 'Salvar'),
        ),
      ],
    );
  }
}
