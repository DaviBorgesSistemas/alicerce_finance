import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// As telas do menu, na ordem do protótipo (`docs/prototipo/alicerce/js/app.js`).
enum Destination {
  inicio(
    path: '/inicio',
    label: 'Início',
    icon: LucideIcons.house,
    subtitle: 'Um retrato da saúde financeira da família hoje',
    arrivesInPhase: 3,
  ),
  lancamentos(
    path: '/lancamentos',
    label: 'Lançamentos',
    icon: LucideIcons.arrowLeftRight,
    subtitle: 'Entradas e saídas do mês, por categoria',
    arrivesInPhase: 1,
  ),
  plano(
    path: '/plano',
    label: 'Plano',
    title: 'Plano de gastos',
    icon: LucideIcons.target,
    subtitle: 'Quanto entra, quanto sai e as metas de cada categoria',
    arrivesInPhase: 3,
  ),
  futuro(
    path: '/futuro',
    label: 'Futuro',
    icon: LucideIcons.umbrella,
    subtitle: 'Aposentadoria e projetos de vida',
    arrivesInPhase: 4,
  ),
  patrimonio(
    path: '/patrimonio',
    label: 'Patrimônio',
    icon: LucideIcons.landmark,
    subtitle: 'Tudo o que a família tem e deve',
    arrivesInPhase: 4,
  ),
  investimentos(
    path: '/investimentos',
    label: 'Investimentos',
    icon: LucideIcons.chartColumn,
    subtitle: 'Objetivos e carteira de ativos',
    arrivesInPhase: 4,
  ),
  protecao(
    path: '/protecao',
    label: 'Proteção',
    icon: LucideIcons.shield,
    subtitle: 'Seguros e cobertura para quem depende de vocês',
    arrivesInPhase: 4,
  ),
  contas(
    path: '/contas',
    label: 'Contas e cartões',
    icon: LucideIcons.wallet,
    subtitle: 'Saldos, limites, faturas e transferências',
    arrivesInPhase: 1,
  ),
  agenda(
    path: '/agenda',
    label: 'Agenda',
    icon: LucideIcons.calendar,
    subtitle: 'Vencimentos, recorrências e o que já passou no mês',
    arrivesInPhase: 3,
  ),
  relatorios(
    path: '/relatorios',
    label: 'Relatórios',
    icon: LucideIcons.chartLine,
    subtitle: 'Fluxo de caixa, tendências por categoria e evolução',
    arrivesInPhase: 3,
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
  final MenuSection section;
  final String? _title;

  /// Título da página (igual ao nome do menu, salvo exceções).
  String get title => _title ?? label;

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
