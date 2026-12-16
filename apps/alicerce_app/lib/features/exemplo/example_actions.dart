import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/session/repositories.dart';
import '../../app/session/session.dart';
import 'example_data.dart';

/// "Ver dados de exemplo" e "Voltar aos meus dados", do menu da família e da
/// faixa que avisa que o exemplo está aberto.
///
/// Lê as dependências na criação, para continuar funcionando depois que o
/// menu que pediu a ação fechou.
final class ExampleActions {
  ExampleActions(WidgetRef ref, {AssetBundle? bundle})
    : _session = ref.read(sessionProvider.notifier),
      _today = ref.read(clockProvider)(),
      _bundle = bundle ?? rootBundle;

  final SessionController _session;
  final DateTime _today;
  final AssetBundle _bundle;

  /// Explica o que vai acontecer e, confirmado, abre o exemplo.
  Future<void> showExample(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!await _confirmShowExample(context)) return;
    try {
      await _session.startExample(
        await loadExampleDocument(_bundle, now: _today),
      );
    } on Object {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Não foi possível abrir os dados de exemplo. Seus dados '
              'continuam como estavam.',
            ),
          ),
        );
    }
  }

  /// Sai do exemplo e descarta o que foi mexido nele.
  Future<void> backToMyData() => _session.leaveExample();

  static Future<bool> _confirmShowExample(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ver dados de exemplo?'),
        content: const Text(
          'Você vai ver uma família fictícia, com 3 meses de lançamentos, '
          'para conhecer o Alicerce. Seus dados não mudam: o exemplo fica '
          'separado e o que você mexer nele é descartado quando voltar.',
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Ver exemplo'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }
}
