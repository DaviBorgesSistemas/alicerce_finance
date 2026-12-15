import 'dart:async';

import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/commands/app_commands.dart';
import '../../app/session/repositories.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import '../categorias/categories_provider.dart';
import '../lancamentos/lancamentos_providers.dart';
import 'key_cap.dart';
import 'search_result.dart';
import 'search_results_builder.dart';
import 'widgets/search_result_tile.dart';

/// Espera depois da última tecla antes de procurar nos lançamentos, para não
/// varrer o banco a cada letra digitada.
const _searchDelay = Duration(milliseconds: 150);

/// Abre a busca global (Ctrl+K): telas, ações, categorias, contas, cartões e
/// lançamentos de qualquer mês, num só campo. [context] precisa continuar na
/// tela depois que a janela fechar, pois é por ele que o resultado escolhido
/// navega.
Future<void> showSearchPalette(BuildContext context) => showDialog<void>(
  context: context,
  barrierLabel: 'Fechar a busca',
  builder: (_) => SearchPalette(shellContext: context),
);

class SearchPalette extends ConsumerStatefulWidget {
  const SearchPalette({super.key, required this.shellContext});

  /// O contexto da tela de onde a busca foi aberta.
  final BuildContext shellContext;

  @override
  ConsumerState<SearchPalette> createState() => _SearchPaletteState();
}

class _SearchPaletteState extends ConsumerState<SearchPalette> {
  final _textController = TextEditingController();
  late final _fieldFocus = FocusNode(onKeyEvent: _handleKey);
  Timer? _searchTimer;

  /// Só a resposta da busca mais recente vale; as anteriores chegam atrasadas.
  var _searchNumber = 0;
  var _transactions = <Transaction>[];
  var _hasTransactionSearchFailed = false;
  var _selectedIndex = 0;
  var _results = <SearchResult>[];

  @override
  void dispose() {
    _searchTimer?.cancel();
    _textController.dispose();
    _fieldFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _results = buildSearchResults(
      query: _textController.text,
      categories: ref.watch(categoriesProvider).value ?? const [],
      meansOptions: ref.watch(paymentMeansOptionsProvider).value ?? const [],
      transactions: _transactions,
    );
    final colors = context.colors;
    return Dialog(
      alignment: Alignment.topCenter,
      insetPadding: const EdgeInsets.fromLTRB(24, 72, 24, 24),
      backgroundColor: colors.surface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 560),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SearchField(
              controller: _textController,
              focusNode: _fieldFocus,
              onChanged: _onTextChanged,
            ),
            Divider(height: 1, color: colors.line),
            Flexible(
              child: _ResultsList(
                results: _results,
                query: _textController.text,
                selectedIndex: _selectedIndex,
                hasTransactionSearchFailed: _hasTransactionSearchFailed,
                onSelected: _choose,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onTextChanged(String text) {
    _searchTimer?.cancel();
    setState(() => _selectedIndex = 0);
    if (text.trim().isEmpty) {
      _searchNumber++;
      setState(() {
        _transactions = [];
        _hasTransactionSearchFailed = false;
      });
      return;
    }
    _searchTimer = Timer(_searchDelay, () => _searchTransactions(text));
  }

  Future<void> _searchTransactions(String text) async {
    final searchNumber = ++_searchNumber;
    try {
      final found = await ref.read(transactionRepositoryProvider).search(text);
      if (!mounted || searchNumber != _searchNumber) return;
      setState(() {
        _transactions = found;
        _hasTransactionSearchFailed = false;
      });
    } on Object {
      // A busca nos lançamentos falhou, mas telas, ações e categorias
      // continuam valendo: avisa no fim da lista em vez de fechar tudo.
      if (!mounted || searchNumber != _searchNumber) return;
      setState(() {
        _transactions = [];
        _hasTransactionSearchFailed = true;
      });
    }
  }

  /// Setas escolhem, `Enter` abre. Fica no campo de texto porque, ali, as
  /// setas seriam gastas movendo o cursor.
  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowDown) {
      _moveSelection(1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      _moveSelection(-1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (_selectedIndex < _results.length) _choose(_results[_selectedIndex]);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _moveSelection(int step) {
    if (_results.isEmpty) return;
    setState(
      () => _selectedIndex = (_selectedIndex + step).clamp(
        0,
        _results.length - 1,
      ),
    );
  }

  /// Os comandos são montados antes de fechar a janela: depois dela o
  /// `ref` desta tela não vale mais.
  void _choose(SearchResult result) {
    final commands = AppCommands(widget.shellContext, ref);
    Navigator.of(context).pop();
    commands.perform(result.target);
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        spacing: 12,
        children: [
          Icon(LucideIcons.search, size: 18, color: colors.muted),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              autofocus: true,
              onChanged: onChanged,
              style: AppTypography.body(),
              decoration: const InputDecoration(
                hintText: 'Telas, ações, categorias, contas ou lançamentos…',
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
              ),
            ),
          ),
          const KeyCap('Esc'),
        ],
      ),
    );
  }
}

class _ResultsList extends StatelessWidget {
  const _ResultsList({
    required this.results,
    required this.query,
    required this.selectedIndex,
    required this.hasTransactionSearchFailed,
    required this.onSelected,
  });

  final List<SearchResult> results;
  final String query;
  final int selectedIndex;
  final bool hasTransactionSearchFailed;
  final ValueChanged<SearchResult> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (results.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'Nada encontrado para “${query.trim()}”. Tente outra palavra.',
          style: AppTypography.body().copyWith(color: colors.muted),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(8),
      shrinkWrap: true,
      children: [
        for (var index = 0; index < results.length; index++) ...[
          if (index == 0 ||
              results[index].section != results[index - 1].section)
            _SectionTitle(results[index].section.label),
          SearchResultTile(
            result: results[index],
            isSelected: index == selectedIndex,
            onTap: () => onSelected(results[index]),
          ),
        ],
        if (hasTransactionSearchFailed)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              'Não foi possível buscar nos lançamentos agora. Tente de novo.',
              style: AppTypography.small().copyWith(color: colors.negative),
            ),
          ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
    child: Text(
      label.toUpperCase(),
      style: AppTypography.overline().copyWith(color: context.colors.muted),
    ),
  );
}
