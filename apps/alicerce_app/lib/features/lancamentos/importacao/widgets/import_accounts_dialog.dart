import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/session/repositories.dart';
import '../../../../ui/notice_banner.dart';
import '../../payment_means_option.dart';
import '../import_account_entry.dart';
import '../statement_import_controller.dart';
import 'import_account_fields.dart';
import 'import_default_destination_field.dart';

/// Mostra as contas identificadas no arquivo para o usuário conferir e cria
/// as que faltam. Devolve para onde vai cada lançamento, ou `null` se ele
/// cancelar.
Future<ImportAccountsChoice?> showImportAccountsDialog(
  BuildContext context, {
  required MissingAccounts missing,
  required List<PaymentMeansOption> options,
  required PaymentMeans? defaultMeans,
}) => showDialog<ImportAccountsChoice>(
  context: context,
  builder: (context) => _ImportAccountsDialog(
    missing: missing,
    options: options,
    defaultMeans: defaultMeans,
  ),
);

class _ImportAccountsDialog extends ConsumerStatefulWidget {
  const _ImportAccountsDialog({
    required this.missing,
    required this.options,
    required this.defaultMeans,
  });

  final MissingAccounts missing;
  final List<PaymentMeansOption> options;
  final PaymentMeans? defaultMeans;

  @override
  ConsumerState<_ImportAccountsDialog> createState() =>
      _ImportAccountsDialogState();
}

class _ImportAccountsDialogState extends ConsumerState<_ImportAccountsDialog> {
  static const _width = 600.0;

  final _formKey = GlobalKey<FormState>();
  final _defaultFieldKey = GlobalKey();
  late final List<ImportAccountEntry> _entries = _initialEntries();
  late DefaultDestination? _defaultDestination = _initialDestination();
  bool _hasTriedToSave = false;
  bool _isSaving = false;
  String? _saveError;

  MissingAccounts get _missing => widget.missing;

  bool get _needsDefault => _missing.entriesWithoutAccountCount > 0;

  bool get _isComplete =>
      (!_needsDefault || _defaultDestination != null) &&
      _entries.every((entry) => entry.means != null || entry.toDraft().isValid);

  List<ImportAccountEntry> _initialEntries() {
    if (_missing.hints.isEmpty) {
      return [
        ImportAccountEntry(institution: _missing.suggestedInstitution ?? ''),
      ];
    }
    return [
      for (final hint in _missing.hints)
        ImportAccountEntry.identified(hint, people: _missing.people),
    ];
  }

  DefaultDestination? _initialDestination() {
    final defaultMeans = widget.defaultMeans;
    if (defaultMeans != null) return RegisteredDestination(defaultMeans);
    // Com uma conta só e nenhuma cadastrada, não há o que escolher.
    final hasSingleChoice = _entries.length == 1 && widget.options.isEmpty;
    return hasSingleChoice ? FormAccountDestination(_entries.single) : null;
  }

  @override
  void dispose() {
    for (final entry in _entries) {
      entry.dispose();
    }
    super.dispose();
  }

  void _addEntry() => setState(() => _entries.add(ImportAccountEntry()));

  void _removeEntry(ImportAccountEntry entry) {
    setState(() {
      _entries.remove(entry);
      if (_defaultDestination == FormAccountDestination(entry)) {
        _defaultDestination = null;
      }
    });
    // Os campos usam os controladores até o próximo quadro.
    WidgetsBinding.instance.addPostFrameCallback((_) => entry.dispose());
  }

  String? _institutionProblemOf(ImportAccountEntry entry) => _hasTriedToSave
      ? entry.toDraft().problems()[AccountField.institution]
      : null;

  Future<void> _save() async {
    if (_isSaving) return;
    final hasValidAmounts = _formKey.currentState!.validate();
    setState(() {
      _hasTriedToSave = true;
      _saveError = null;
    });
    if (!hasValidAmounts || !_isComplete) {
      if (_defaultDestination == null) _scrollToDefaultField();
      return;
    }

    setState(() => _isSaving = true);
    final accounts = ref.read(accountRepositoryProvider);
    try {
      for (final entry in _entries) {
        if (entry.means != null) continue;
        entry.createdMeans = AccountMeans(
          await accounts.create(entry.toDraft()),
        );
      }
      if (mounted) Navigator.of(context).pop(_choice());
    } on Object {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = 'Não foi possível salvar as contas. Tente de novo.';
      });
    }
  }

  /// Com várias contas, o campo fica fora da parte visível e o erro dele
  /// passaria despercebido. Espera o próximo quadro, que já tem a mensagem.
  void _scrollToDefaultField() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final fieldContext = _defaultFieldKey.currentContext;
      if (fieldContext == null) return;
      Scrollable.ensureVisible(
        fieldContext,
        alignment: 1,
        duration: const Duration(milliseconds: 200),
      ).ignore();
    });
  }

  ImportAccountsChoice _choice() => ImportAccountsChoice(
    defaultMeans: _defaultDestination?.means,
    meansByHint: {for (final entry in _entries) ?entry.hint: ?entry.means},
  );

  @override
  Widget build(BuildContext context) {
    final hasIdentifiedAccounts = _missing.hints.isNotEmpty;
    // Fechar no meio da gravação deixaria contas criadas sem importar nada.
    return PopScope(
      canPop: !_isSaving,
      child: AlertDialog(
        title: Text(
          hasIdentifiedAccounts
              ? 'Contas encontradas no arquivo'
              : 'De qual conta é este arquivo?',
        ),
        content: SizedBox(
          width: _width,
          child: SingleChildScrollView(
            child: Form(key: _formKey, child: _buildFields()),
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: _isSaving ? null : _save,
            child: Text(_isSaving ? 'Salvando…' : 'Salvar contas e continuar'),
          ),
        ],
      ),
    );
  }

  Widget _buildFields() {
    final saveError = _saveError;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Text(
          _missing.hints.isEmpty
              ? 'Preencha os dados da conta para continuar.'
              : 'Confira os dados. Os lançamentos que citam uma destas contas '
                    'entram nela.',
        ),
        for (final entry in _entries)
          ImportAccountFields(
            key: ObjectKey(entry),
            entry: entry,
            options: widget.options,
            people: _missing.people,
            enabled: !_isSaving,
            institutionProblem: _institutionProblemOf(entry),
            onChanged: setState,
            onRemove: entry.hint == null && _entries.length > 1
                ? () => _removeEntry(entry)
                : null,
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _isSaving ? null : _addEntry,
            icon: const Icon(LucideIcons.plus, size: 18),
            label: const Text('Adicionar outra conta'),
          ),
        ),
        if (_needsDefault)
          ImportDefaultDestinationField(
            key: _defaultFieldKey,
            entryCount: _missing.entriesWithoutAccountCount,
            formAccounts: _entries,
            options: widget.options,
            selected: _defaultDestination,
            errorText: _hasTriedToSave && _defaultDestination == null
                ? 'Escolha a conta destes lançamentos.'
                : null,
            onChanged: _isSaving
                ? null
                : (destination) =>
                      setState(() => _defaultDestination = destination),
          ),
        if (saveError != null)
          NoticeBanner(
            icon: LucideIcons.circleAlert,
            isError: true,
            message: saveError,
          ),
      ],
    );
  }
}
