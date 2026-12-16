import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/theme/app_colors.dart';
import '../../ui/format/formatters.dart';

/// O que fazer a partir de uma mensagem da nota (a ação ao lado do problema).
enum HealthAction {
  /// Abre a tela Plano.
  openPlan('Ajustar plano'),

  /// Abre a tela Patrimônio, para ver as dívidas.
  viewDebts('Ver dívidas'),

  /// Abre a tela Patrimônio, para cadastrar contas, investimentos e bens.
  registerAssets('Cadastrar bens'),

  /// Abre a tela Investimentos, para alocar dinheiro na reserva.
  allocate('Alocar'),

  /// Abre a tela Futuro, para ver os projetos.
  viewProjects('Ver projetos'),

  /// Abre a tela Futuro, no simulador de aposentadoria.
  viewFuture('Ver futuro'),

  /// Abre a tela Futuro, para informar o que falta no simulador.
  openFuture('Abrir Futuro'),

  /// Abre Lançamentos no mês de hoje, só com os sem categoria.
  categorize('Categorizar');

  const HealthAction(this.label);

  final String label;
}

/// Nome, ícone e o que cada pilar mede (nomes próprios do Alicerce).
extension HealthPillarTexts on HealthPillar {
  String get label => switch (this) {
    HealthPillar.monthControl => 'Controle do mês',
    HealthPillar.wealthSolidity => 'Solidez patrimonial',
    HealthPillar.independence => 'Rumo à independência',
    HealthPillar.reservesAndGoals => 'Reservas e objetivos',
  };

  IconData get icon => switch (this) {
    HealthPillar.monthControl => LucideIcons.arrowLeftRight,
    HealthPillar.wealthSolidity => LucideIcons.landmark,
    HealthPillar.independence => LucideIcons.umbrella,
    HealthPillar.reservesAndGoals => LucideIcons.piggyBank,
  };
}

/// Nome e cor de cada faixa da nota (SAU-02, nomes próprios do Alicerce).
extension HealthZoneTexts on HealthZone {
  String get label => switch (this) {
    HealthZone.critical => 'Crítico',
    HealthZone.atRisk => 'Em risco',
    HealthZone.attention => 'Atenção',
    HealthZone.healthy => 'Saudável',
    HealthZone.excellent => 'Excelente',
  };

  Color colorIn(AppColors colors) => switch (this) {
    HealthZone.critical => colors.negative,
    HealthZone.atRisk => colors.orange,
    HealthZone.attention => colors.amber,
    HealthZone.healthy => colors.positive,
    HealthZone.excellent => colors.blue,
  };
}

/// A frase de uma mensagem, com o número em destaque, e a ação que resolve.
final class HealthMessageText {
  const HealthMessageText({
    required this.before,
    required this.highlight,
    required this.after,
    this.action,
  });

  factory HealthMessageText.of(HealthMessage message) => switch (message) {
    SpendingWithinIncome(:final spendingRatio) => HealthMessageText(
      before: 'Muito bom! Os gastos do plano ficam em ',
      highlight: Formatters.percent(spendingRatio),
      after: ' da renda.',
    ),
    SpendingAboveIncome(:final excessRatio) => HealthMessageText(
      before: 'Cuidado: o plano gasta ',
      highlight: Formatters.percent(excessRatio),
      after:
          ' a mais do que vocês ganham. Revise as médias e as metas de '
          'gasto.',
      action: HealthAction.openPlan,
    ),
    HighDebtShare(:final share) => HealthMessageText(
      before: 'Dívidas e financiamentos ocupam ',
      highlight: Formatters.percent(share),
      after: ' dos gastos do plano. O ideal é ficar abaixo de 10%.',
      action: HealthAction.openPlan,
    ),
    UncategorizedTransactions(:final count) => HealthMessageText(
      before: '',
      highlight: Formatters.count(count, 'lançamento', 'lançamentos'),
      after: count == 1
          ? ' deste mês está sem categoria e fica fora das metas.'
          : ' deste mês estão sem categoria e ficam fora das metas.',
      action: HealthAction.categorize,
    ),
    NoDebts() => const HealthMessageText(
      before: '',
      highlight: 'Vocês não têm saldo devedor',
      after: ' registrado no patrimônio.',
    ),
    DebtsOverAssets(:final debtsTotal, :final shareOfAssets) =>
      HealthMessageText(
        before: 'O saldo devedor é de ',
        highlight: Formatters.money(debtsTotal),
        after: ' (${Formatters.percent(shareOfAssets)} dos ativos).',
        action: HealthAction.viewDebts,
      ),
    EmergencyReserveFunded(:final ratio) => HealthMessageText(
      before: 'Vocês possuem ',
      highlight: Formatters.percent(ratio),
      after: ' da meta de reserva de emergência alocada.',
      action: ratio < 1 ? HealthAction.allocate : null,
    ),
    ShortTermProjectsFunded(:final ratio) => HealthMessageText(
      before: '',
      highlight: Formatters.percent(ratio),
      after: ' alocado para os projetos de curto prazo (até 2 anos).',
      action: ratio < 1 ? HealthAction.viewProjects : null,
    ),
    SavingsCoverProjects(:final projectedSavings, :final neededByProjects) =>
      HealthMessageText(
        before:
            'Vocês pouparão mais do que os projetos consumirão nos '
            'próximos ${ProjectsVersusSavings.windowYears} anos: ',
        highlight: Formatters.money(projectedSavings),
        after:
            ' de poupança para ${Formatters.money(neededByProjects)} '
            'que ainda faltam guardar.',
      ),
    SavingsShortOfProjects(:final projectedSavings, :final neededByProjects) =>
      HealthMessageText(
        before:
            'Nos próximos ${ProjectsVersusSavings.windowYears} anos, os '
            'projetos ainda precisam de ',
        highlight: Formatters.money(neededByProjects),
        after: projectedSavings.isPositive
            ? ' e o plano poupa ${Formatters.money(projectedSavings)} nesse '
                  'período.'
            : ' e o plano de hoje não sobra nada para poupar.',
        action: HealthAction.viewProjects,
      ),
    IncomeGeneratingAssets(:final share) => HealthMessageText(
      before: '',
      highlight: Formatters.percent(share),
      after: ' dos ativos estão gerando renda.',
    ),
    RetirementCapitalFunded(:final ratio) => HealthMessageText(
      before: 'O patrimônio projetado representa ',
      highlight: Formatters.percent(ratio),
      after: ' do necessário para a independência financeira.',
      action: ratio < 1 ? HealthAction.viewFuture : null,
    ),
    RetirementContributionNeeded(
      :final monthlyContribution,
      :final retireAge,
    ) =>
      HealthMessageText(
        before: 'Para chegar lá, invistam cerca de ',
        highlight: '${Formatters.money(monthlyContribution)}/mês',
        after: ' até os $retireAge anos.',
      ),
  };

  /// O que pedir quando o pilar de independência ainda não tem nota.
  factory HealthMessageText.ofRetirementSetup(RetirementSetupStep missing) =>
      switch (missing) {
        RetirementSetupStep.birthDate => const HealthMessageText(
          before: 'Informe a ',
          highlight: 'data de nascimento',
          after: ' de quem vai se aposentar para calcular.',
          action: HealthAction.openFuture,
        ),
        RetirementSetupStep.desiredIncome => const HealthMessageText(
          before: 'Defina a ',
          highlight: 'renda desejada',
          after: ' na aposentadoria para calcular.',
          action: HealthAction.openFuture,
        ),
      };

  final String before;
  final String highlight;
  final String after;
  final HealthAction? action;

  String get plainText => '$before$highlight$after';
}
