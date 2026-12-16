import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/session/repositories.dart';
import '../../ui/undo_snack_bar.dart';
import 'rule_labels.dart';

/// Excluir uma regra direto da lista, com "Desfazer" em vez de confirmação.
Future<void> deleteRule(
  BuildContext context,
  WidgetRef ref,
  CategorizationRule rule,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final rules = ref.read(categorizationRuleRepositoryProvider);
  try {
    await rules.delete(rule.id);
  } on Object catch (error) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          ruleFailureMessage(
            error,
            fallback: 'Não foi possível excluir a regra. Tente de novo.',
          ),
        ),
      ),
    );
    return;
  }
  showUndoSnackBarOn(
    messenger,
    message: 'Regra excluída. Os lançamentos já categorizados não mudam.',
    onUndo: () => _restore(messenger, rules, rule.id),
  );
}

Future<void> _restore(
  ScaffoldMessengerState messenger,
  CategorizationRuleRepository rules,
  String ruleId,
) async {
  try {
    await rules.restore(ruleId);
  } on Object catch (error) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          ruleFailureMessage(
            error,
            fallback: 'Não foi possível desfazer. Crie a regra de novo.',
          ),
        ),
      ),
    );
  }
}
