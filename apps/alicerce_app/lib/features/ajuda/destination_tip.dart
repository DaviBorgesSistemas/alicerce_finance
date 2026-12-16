import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/navigation/destinations.dart';
import '../../app/session/repositories.dart';
import '../../app/theme/app_sizes.dart';
import '../../ui/first_use_tip.dart';
import 'first_use_tip_providers.dart';
import 'first_use_tip_texts.dart';

/// A dica de primeiro uso de [destination], logo acima da página; não ocupa
/// espaço se a tela não tem dica, se ela já foi dispensada ou enquanto ainda
/// não se sabe (para a dica não piscar na tela de quem já a dispensou).
class DestinationTip extends ConsumerWidget {
  const DestinationTip({super.key, required this.destination});

  final Destination? destination;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = destination;
    final message = current == null ? null : firstUseTipFor(current);
    final dismissed = ref.watch(dismissedTipIdsProvider).value;
    if (current == null ||
        message == null ||
        dismissed == null ||
        dismissed.contains(current.name)) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.pagePadding,
        0,
        AppSizes.pagePadding,
        12,
      ),
      child: FirstUseTip(
        message: message,
        onDismiss: () =>
            ref.read(firstUseTipsRepositoryProvider).dismiss(current.name),
      ),
    );
  }
}
