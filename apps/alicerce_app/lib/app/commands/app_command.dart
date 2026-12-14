import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// As ações que o usuário pode pedir de qualquer tela, pela busca (Ctrl+K)
/// ou por um atalho de teclado. Quem executa cada uma é o [AppCommands].
enum AppCommand {
  newTransaction(
    label: 'Novo lançamento',
    icon: LucideIcons.plus,
    shortcutKey: 'N',
  ),
  newTransfer(
    label: 'Nova transferência entre contas',
    icon: LucideIcons.arrowRightLeft,
    shortcutKey: 'T',
  ),
  importStatement(
    label: 'Importar extrato (CSV, OFX ou planilha)',
    icon: LucideIcons.upload,
  ),
  exportBackup(label: 'Exportar backup (JSON)', icon: LucideIcons.download),
  showShortcuts(
    label: 'Atalhos de teclado',
    icon: LucideIcons.keyboard,
    shortcutKey: '?',
  );

  const AppCommand({required this.label, required this.icon, this.shortcutKey});

  final String label;
  final IconData icon;

  /// A tecla do atalho, para mostrar ao lado do nome; `null` se não tem.
  final String? shortcutKey;
}
