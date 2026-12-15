import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/empty_state.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/money_text.dart';
import '../../../ui/section_bubble.dart';
import '../insurance_presentation.dart';
import '../protecao_providers.dart';
import 'policy_form.dart';

/// "Apólices" da aba aberta: seguradora, tipo, segurado, prêmio, renovação
/// e capital segurado, com o total dos prêmios (PRO-05).
class PoliciesCard extends StatelessWidget {
  const PoliciesCard({super.key, required this.view});

  final ProtectionView view;

  void _add(BuildContext context) => showPolicyForm(
    context,
    holders: view.holders,
    initialInsuredId: view.selectedHolder?.id,
  );

  @override
  Widget build(BuildContext context) {
    final policies = view.policies;
    return AppCard(
      title: 'Apólices',
      trailing: policies.isEmpty
          ? null
          : OutlinedButton.icon(
              onPressed: () => _add(context),
              icon: const Icon(LucideIcons.plus, size: 16),
              label: const Text('Adicionar apólice'),
            ),
      child: policies.isEmpty
          ? EmptyState(
              icon: LucideIcons.shield,
              message: view.isFamilyView
                  ? 'Vocês ainda não têm apólices cadastradas.\nCadastre os '
                        'seguros para ver a cobertura de vida e as renovações '
                        'na Agenda.'
                  : '${view.selectedHolder!.name} ainda não tem apólices '
                        'cadastradas.',
              action: FilledButton.icon(
                onPressed: () => _add(context),
                icon: const Icon(LucideIcons.plus, size: 18),
                label: const Text('Adicionar apólice'),
              ),
            )
          : _PolicyList(view: view),
    );
  }
}

class _PolicyList extends StatelessWidget {
  const _PolicyList({required this.view});

  final ProtectionView view;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final totalPremium = Money.sum(
      view.policies.map((policy) => policy.premium),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        for (final policy in view.policies)
          _PolicyRow(policy: policy, view: view),
        Divider(color: colors.line, height: 16),
        Row(
          children: [
            Expanded(
              child: Text(
                'Prêmios mensais',
                style: AppTypography.body().copyWith(color: colors.muted),
              ),
            ),
            MoneyText(totalPremium, size: 15),
          ],
        ),
      ],
    );
  }
}

class _PolicyRow extends StatelessWidget {
  const _PolicyRow({required this.policy, required this.view});

  final InsurancePolicy policy;
  final ProtectionView view;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      spacing: 12,
      children: [
        SectionBubble(icon: insuranceIconOf(policy.type)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${policy.insurer} · ${policy.type.label}',
                style: AppTypography.body(weight: FontWeight.w600),
              ),
              Text(
                _details(),
                style: AppTypography.small().copyWith(color: colors.muted),
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            MoneyText(policy.coverage, size: 15),
            Text(
              'capital segurado',
              style: AppTypography.small().copyWith(color: colors.muted),
            ),
          ],
        ),
        IconButton(
          tooltip: 'Editar apólice ${policy.insurer}',
          onPressed: () =>
              showPolicyForm(context, holders: view.holders, existing: policy),
          icon: const Icon(LucideIcons.pencil, size: 18),
        ),
      ],
    );
  }

  /// "Ana · R$ 189,00/mês · renova 10/03/2027"; sem data, sem a renovação.
  String _details() {
    final renewal = policy.renewalDate;
    return [
      view.insuredNameOf(policy),
      '${Formatters.money(policy.premium)}/mês',
      if (renewal != null) 'renova ${Formatters.date(renewal)}',
    ].join(' · ');
  }
}
