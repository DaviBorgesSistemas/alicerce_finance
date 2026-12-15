import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/busca/search_palette.dart';
import '../commands/app_command.dart';
import '../commands/app_commands.dart';
import '../navigation/destinations.dart';

/// Quanto tempo o app espera pela letra depois do "G" ("G, depois L").
const _goToLetterWindow = Duration(milliseconds: 1200);

/// Os atalhos de teclado de qualquer tela, como no protótipo:
///
/// | Tecla | O que faz |
/// |---|---|
/// | Ctrl+K ou `/` | abre a busca global |
/// | `N` | novo lançamento |
/// | `T` | nova transferência |
/// | `G`, depois uma letra | vai para uma tela (letra em [Destination.goToKey]) |
/// | `?` | mostra os atalhos |
///
/// As teclas sem Ctrl só valem fora de campos de texto (senão não dava para
/// digitar "n" numa descrição). Janelas e painéis abertos ficam à frente da
/// tela e recebem as teclas antes: com um painel aberto, só ele responde.
class AppShortcuts extends ConsumerStatefulWidget {
  const AppShortcuts({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppShortcuts> createState() => _AppShortcutsState();
}

class _AppShortcutsState extends ConsumerState<AppShortcuts> {
  Timer? _goToLetterTimer;
  var _isWaitingForGoToLetter = false;

  @override
  void dispose() {
    _goToLetterTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Focus(autofocus: true, onKeyEvent: _handleKey, child: widget.child);

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final keyboard = HardwareKeyboard.instance;
    final hasCtrl = keyboard.isControlPressed || keyboard.isMetaPressed;

    if (hasCtrl && event.logicalKey == LogicalKeyboardKey.keyK) {
      showSearchPalette(context).ignore();
      return KeyEventResult.handled;
    }
    if (hasCtrl || keyboard.isAltPressed || _isTypingInTextField()) {
      return KeyEventResult.ignored;
    }
    return _handleLetter(event.character?.toLowerCase());
  }

  KeyEventResult _handleLetter(String? character) {
    if (character == null) return KeyEventResult.ignored;
    if (_isWaitingForGoToLetter) return _goToScreenOf(character);

    switch (character) {
      case 'g':
        _waitForGoToLetter();
      case '/':
        showSearchPalette(context).ignore();
      case 'n':
        _run(AppCommand.newTransaction);
      case 't':
        _run(AppCommand.newTransfer);
      case '?':
        _run(AppCommand.showShortcuts);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  void _waitForGoToLetter() {
    _isWaitingForGoToLetter = true;
    _goToLetterTimer?.cancel();
    _goToLetterTimer = Timer(
      _goToLetterWindow,
      () => _isWaitingForGoToLetter = false,
    );
  }

  KeyEventResult _goToScreenOf(String letter) {
    _goToLetterTimer?.cancel();
    _isWaitingForGoToLetter = false;
    final destination = Destination.fromGoToKey(letter);
    if (destination == null) return KeyEventResult.ignored;
    AppCommands(context, ref).goTo(destination);
    return KeyEventResult.handled;
  }

  void _run(AppCommand command) => AppCommands(context, ref).run(command);

  /// Quem está digitando num campo de texto não quer que "n" abra um painel.
  static bool _isTypingInTextField() =>
      FocusManager.instance.primaryFocus?.context
          ?.findAncestorWidgetOfExactType<EditableText>() !=
      null;
}
