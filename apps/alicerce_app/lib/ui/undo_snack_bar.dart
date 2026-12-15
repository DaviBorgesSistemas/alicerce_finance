import 'package:material_ui/material_ui.dart';

/// Aviso de ação feita com o botão "Desfazer" (ex.: "Conta excluída."), no
/// lugar de pedir confirmação antes.
void showUndoSnackBar(
  BuildContext context, {
  required String message,
  required VoidCallback onUndo,
}) => showUndoSnackBarOn(
  ScaffoldMessenger.of(context),
  message: message,
  onUndo: onUndo,
);

/// Como [showUndoSnackBar], para quando a tela que pediu a ação já fechou
/// (ex.: excluir pelo painel de edição): o [messenger] é obtido antes.
void showUndoSnackBarOn(
  ScaffoldMessengerState messenger, {
  required String message,
  required VoidCallback onUndo,
}) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 6),
        action: SnackBarAction(label: 'Desfazer', onPressed: onUndo),
      ),
    );
}
