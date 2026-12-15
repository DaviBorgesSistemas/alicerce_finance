import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// As telas do menu, na ordem do protótipo (`docs/prototipo/alicerce/js/app.js`).
enum Destination {
  inicio(
    path: '/inicio',
    label: 'Início',
    icon: LucideIcons.house,
    subtitle: 'Um retrato da saúde financeira da família hoje',
    arrivesInPhase: 2,
    goToKey: 'i',
  ),
  lancamentos(
    path: '/lancamentos',
    label: 'Lançamentos',
    icon: LucideIcons.arrowLeftRight,
    subtitle: 'Entradas e saídas do mês, por categoria',
    arrivesInPhase: 1,
    goToKey: 'l',
  ),
  plano(
    path: '/plano',
    label: 'Plano',
    title: 'Plano de gastos',
    icon: LucideIcons.target,
    subtitle: 'Quanto entra, quanto sai e as metas de cada categoria',
    arrivesInPhase: 2,
    goToKey: 'p',
  ),
  futuro(
    path: '/futuro',
    label: 'Futuro',
    icon: LucideIcons.umbrella,
    subtitle: 'Aposentadoria e projetos de vida',
    arrivesInPhase: 3,
    goToKey: 'f',
  ),
  patrimonio(
    path: '/patrimonio',
    label: 'Patrimônio',
    icon: LucideIcons.landmark,
    subtitle: 'Tudo o que a família tem e deve',
    arrivesInPhase: 3,
    goToKey: 'm',
  ),
  investimentos(
    path: '/investimentos',
    label: 'Investimentos',
    icon: LucideIcons.chartColumn,
    subtitle: 'Objetivos e carteira de ativos',
    arrivesInPhase: 3,
    goToKey: 'v',
  ),
  protecao(
    path: '/protecao',
    label: 'Proteção',
    icon: LucideIcons.shield,
    subtitle: 'Seguros e cobertura para quem depende de vocês',
    arrivesInPhase: 3,
    goToKey: 'o',
  ),
  contas(
    path: '/contas',
    label: 'Contas e cartões',
    icon: LucideIcons.wallet,
    subtitle: 'Saldos, limites, faturas e transferências',
    arrivesInPhase: 1,
    goToKey: 'c',
  ),
  agenda(
    path: '/agenda',
    label: 'Agenda',
    icon: LucideIcons.calendar,
    subtitle: 'Vencimentos, recorrências e o que já passou no mês',
    arrivesInPhase: 2,
    goToKey: 'a',
  ),
  relatorios(
    path: '/relatorios',
    label: 'Relatórios',
    icon: LucideIcons.chartLine,
    subtitle: 'Fluxo de caixa, tendências por categoria e gastos por tag',
    arrivesInPhase: 2,
    goToKey: 'r',
  ),
  categorias(
    path: '/categorias',
    label: 'Categorias',
    icon: LucideIcons.tags,
    subtitle: 'Como os lançamentos são organizados',
    arrivesInPhase: 1,
    section: MenuSection.general,
  );

  const Destination({
    required this.path,
    required this.label,
    required this.icon,
    required this.subtitle,
    required this.arrivesInPhase,
    String? title,
    this.goToKey,
    this.section = MenuSection.main,
  }) : _title = title;

  final String path;

  /// Nome no menu.
  final String label;
  final IconData icon;

  /// Linha abaixo do título da página.
  final String subtitle;

  /// Fase do roadmap em que a tela fica pronta.
  final int arrivesInPhase;

  /// A letra do atalho "G, depois a letra" que leva a esta tela; `null` se a
  /// tela não tem atalho.
  final String? goToKey;
  final MenuSection section;
  final String? _title;

  /// Título da página (igual ao nome do menu, salvo exceções).
  String get title => _title ?? label;

  /// A tela do atalho "G, depois [key]", sem diferenciar maiúsculas.
  static Destination? fromGoToKey(String key) {
    for (final destination in values) {
      if (destination.goToKey == key.toLowerCase()) return destination;
    }
    return null;
  }

  static Destination? fromPath(String path) {
    for (final destination in values) {
      if (path == destination.path || path.startsWith('${destination.path}/')) {
        return destination;
      }
    }
    return null;
  }
}

enum MenuSection {
  main('Menu'),
  general('Geral');

  const MenuSection(this.label);

  final String label;
}
