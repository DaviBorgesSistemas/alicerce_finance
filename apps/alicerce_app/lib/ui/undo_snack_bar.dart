import 'package:flutter/material.dart';

/// Aviso de ação feita com o botão "Desfazer" (ex.: "Conta excluída."), no
/// lugar de pedir confirmação antes.
void showUndoSnackBar(
  BuildContext context, {
  required String message,
  required VoidCallback onUndo,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 6),
        action: SnackBarAction(label: 'Desfazer', onPressed: onUndo),
      ),
    );
}
