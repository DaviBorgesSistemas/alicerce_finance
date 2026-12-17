import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_sizes.dart';
import '../../ui/load_error.dart';
import '../../ui/skeleton_lines.dart';
import 'protecao_providers.dart';
import 'widgets/holder_tabs.dart';
import 'widgets/life_cover_card.dart';
import 'widgets/need_blocks_card.dart';
import 'widgets/policies_card.dart';
import '../../app/theme/screen_size.dart';

/// Proteção: "quem depende de nós está protegido?". Abas por titular, a
/// cobertura de vida necessária contra a atual e as apólices.
class ProtecaoPage extends ConsumerWidget {
  const ProtecaoPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(protectionViewProvider);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        context.pagePadding,
        4,
        context.pagePadding,
        48,
      ),
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.contentMaxWidth),
          child: switch (view) {
            AsyncData(:final value) => _Content(view: value),
            AsyncError() => LoadError(
              message: 'Não foi possível carregar a proteção.',
              onRetry: () => retryProtection(ref),
            ),
            _ => const SkeletonLines(count: 4, lineHeight: 72),
          },
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.view});

  final ProtectionView view;

  static const _sideColumnWidth = 440.0;

  @override
  Widget build(BuildContext context) {
    final main = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSizes.gridGap,
      children: [
        LifeCoverCard(view: view),
        NeedBlocksCard(view: view),
      ],
    );
    final policies = PoliciesCard(view: view);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSizes.gridGap,
      children: [
        HolderTabs(view: view),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < AppSizes.twoColumnsMinWidth) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSizes.gridGap,
                children: [main, policies],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSizes.gridGap,
              children: [
                Expanded(child: main),
                SizedBox(width: _sideColumnWidth, child: policies),
              ],
            );
          },
        ),
      ],
    );
  }
}
