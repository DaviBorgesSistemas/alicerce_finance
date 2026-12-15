import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/session/repositories.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/format/formatters.dart';
import '../retirement_controller.dart';
import 'retirement_slider.dart';

/// Os cinco controles deslizantes do simulador (FUT-01) e os botões que
/// salvam ou descartam os ajustes (FUT-06).
class RetirementControlsCard extends ConsumerWidget {
  const RetirementControlsCard({super.key, required this.projection});

  final RetirementProjection projection;

  static const _latestRetireAge = 85;
  static const _maxDesiredIncomeReais = 60000;
  static const _maxOtherIncomeReais = 30000;
  static const _maxContributionReais = 20000;
  static const _maxRealRateBp = 1000;
  static const _realRateStepBp = 50;
  static const _centsPerReal = 100;

  RetirementPlan get _plan => projection.plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final isDirty = ref.watch(isRetirementDraftDirtyProvider);
    final problems = _plan.problems().values.toList();
    void change(RetirementPlan plan) =>
        ref.read(retirementDraftProvider.notifier).change(plan);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          RetirementSlider(
            label: 'Idade de aposentadoria',
            valueLabel: '${_plan.retireAge} anos',
            value: _plan.retireAge,
            min: projection.currentAge + 1,
            max: _latestRetireAge,
            step: 1,
            onChanged: (age) => change(_plan.copyWith(retireAge: age)),
          ),
          RetirementSlider(
            label: 'Renda desejada (mês)',
            valueLabel: Formatters.money(_plan.desiredIncome),
            value: _reaisOf(_plan.desiredIncome),
            min: 0,
            max: _maxDesiredIncomeReais,
            step: 500,
            onChanged: (reais) =>
                change(_plan.copyWith(desiredIncome: _moneyOf(reais))),
          ),
          RetirementSlider(
            label: 'Outras fontes de renda (mês)',
            valueLabel: Formatters.money(_plan.otherIncome),
            value: _reaisOf(_plan.otherIncome),
            min: 0,
            max: _maxOtherIncomeReais,
            step: 250,
            onChanged: (reais) =>
                change(_plan.copyWith(otherIncome: _moneyOf(reais))),
          ),
          RetirementSlider(
            label: 'Investimento mensal',
            valueLabel: Formatters.money(_plan.monthlyContribution),
            value: _reaisOf(_plan.monthlyContribution),
            min: 0,
            max: _maxContributionReais,
            step: 100,
            onChanged: (reais) =>
                change(_plan.copyWith(monthlyContribution: _moneyOf(reais))),
          ),
          RetirementSlider(
            label: 'Rentabilidade real (a.a.)',
            valueLabel: Formatters.percentPrecise(_plan.realRateBp / 10000),
            value: _plan.realRateBp,
            min: 0,
            max: _maxRealRateBp,
            step: _realRateStepBp,
            onChanged: (basisPoints) =>
                change(_plan.copyWith(realRateBp: basisPoints)),
          ),
          for (final problem in problems)
            Text(
              problem,
              style: AppTypography.small().copyWith(color: colors.negative),
            ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Text(
                'Idade atual: ${projection.currentAge} · '
                'expectativa: ${_plan.lifeExpectancy}',
                style: AppTypography.small().copyWith(color: colors.muted),
              ),
              Wrap(
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: isDirty
                        ? ref.read(retirementDraftProvider.notifier).discard
                        : null,
                    child: const Text('Desfazer'),
                  ),
                  FilledButton(
                    onPressed: isDirty && problems.isEmpty
                        ? () => _save(context, ref)
                        : null,
                    child: const Text('Salvar meta'),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _save(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(retirementRepositoryProvider).save(_plan);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Meta de aposentadoria salva')),
        );
    } on Object {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Não foi possível salvar a meta. Tente de novo.'),
          ),
        );
    }
  }

  static int _reaisOf(Money money) => money.cents ~/ _centsPerReal;

  static Money _moneyOf(int reais) => Money.fromCents(reais * _centsPerReal);
}
