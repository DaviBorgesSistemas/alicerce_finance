import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/empty_state.dart';
import '../../../ui/load_error.dart';
import '../../../ui/money_text.dart';
import '../../../ui/skeleton_lines.dart';
import '../../contas/owner_names.dart';
import '../../familia/people_provider.dart';
import '../patrimonio_providers.dart';
import '../possession_presentation.dart';
import 'possession_form.dart';
import '../../../ui/section_bubble.dart';

/// "Bens" (PAT-02): imóveis, veículos e outros bens, com o valor estimado.
class PossessionsCard extends ConsumerWidget {
  const PossessionsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final possessions = ref.watch(possessionsProvider);
    final people = ref.watch(peopleProvider);
    final loadedPeople = people.value;

    void openForm([Possession? existing]) => showPossessionForm(
      context,
      people: loadedPeople ?? const [],
      existing: existing,
    );

    final Widget content;
    if (possessions.hasError || people.hasError) {
      content = LoadError(
        message: 'Não foi possível carregar os bens.',
        onRetry: () {
          ref.invalidate(possessionsProvider);
          ref.invalidate(peopleProvider);
        },
      );
    } else if (possessions.value case final loaded? when loadedPeople != null) {
      content = loaded.isEmpty
          ? EmptyState(
              icon: LucideIcons.house,
              message:
                  'Nenhum bem cadastrado.\nCadastre imóveis, veículos e outros '
                  'bens para acompanhar o patrimônio completo.',
              action: FilledButton.icon(
                onPressed: openForm,
                icon: const Icon(LucideIcons.plus, size: 18),
                label: const Text('Adicionar bem'),
              ),
            )
          : Column(
              children: [
                for (final possession in loaded)
                  _PossessionRow(
                    possession: possession,
                    ownerName: _ownerLabel(possession, loadedPeople),
                    onEdit: () => openForm(possession),
                  ),
              ],
            );
    } else {
      content = const SkeletonLines();
    }
    return AppCard(
      title: 'Bens',
      trailing: OutlinedButton.icon(
        onPressed: loadedPeople == null ? null : openForm,
        icon: const Icon(LucideIcons.plus, size: 16),
        label: const Text('Adicionar bem'),
      ),
      child: content,
    );
  }

  static String _ownerLabel(Possession possession, List<Person> people) =>
      possession.ownerPersonId == null
      ? 'Família'
      : ownerNameOf(possession.ownerPersonId, people);
}

class _PossessionRow extends StatelessWidget {
  const _PossessionRow({
    required this.possession,
    required this.ownerName,
    required this.onEdit,
  });

  final Possession possession;
  final String ownerName;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        spacing: 12,
        children: [
          SectionBubble(icon: possessionIconOf(possession.type)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  possession.name,
                  style: AppTypography.body(weight: FontWeight.w600),
                ),
                Text(
                  '${possession.type.label} · $ownerName',
                  style: AppTypography.small().copyWith(color: colors.muted),
                ),
              ],
            ),
          ),
          MoneyText(possession.value, size: 15),
          IconButton(
            tooltip: 'Editar ${possession.name}',
            onPressed: onEdit,
            icon: const Icon(LucideIcons.pencil, size: 18),
          ),
        ],
      ),
    );
  }
}
