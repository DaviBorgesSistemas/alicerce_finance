import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/exemplo/example_actions.dart';
import '../../ui/notice_banner.dart';
import '../session/session.dart';
import '../theme/app_sizes.dart';

/// Faixa que avisa que os dados na tela são de exemplo e oferece a volta aos
/// dados da família. Não ocupa espaço fora do modo exemplo.
class ExampleBanner extends ConsumerWidget {
  const ExampleBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (session is! Unlocked || !session.isExample) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.pagePadding,
        0,
        AppSizes.pagePadding,
        12,
      ),
      child: NoticeBanner(
        icon: LucideIcons.flaskConical,
        message:
            'Você está vendo dados de exemplo. Nada do que fizer aqui afeta '
            'os dados da sua família.',
        action: FilledButton(
          onPressed: () => ExampleActions(ref).backToMyData(),
          child: const Text('Voltar aos meus dados'),
        ),
      ),
    );
  }
}
