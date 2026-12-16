import '../../app/navigation/destinations.dart';

/// A dica de primeiro uso de cada tela: uma frase que diz para que a tela
/// serve e o gesto mais útil dela. O id da dica é o `name` da tela e nunca
/// muda, para uma dica dispensada continuar dispensada se o texto mudar.
String? firstUseTipFor(Destination destination) => switch (destination) {
  Destination.inicio =>
    'Aqui está o retrato do mês. Cada aviso tem um botão ao lado para '
        'resolver o problema na hora.',
  Destination.lancamentos =>
    'Aqui você vê para onde o dinheiro foi. Troque de mês pelas setas e '
        'aperte N para registrar um lançamento.',
  Destination.plano =>
    'Defina a meta de cada categoria e acompanhe se o mês está dentro dela.',
  Destination.futuro =>
    'Simule a aposentadoria e planeje os projetos de vida da família.',
  Destination.patrimonio =>
    'Some o que a família tem e o que deve para ver o patrimônio líquido.',
  Destination.investimentos =>
    'Cadastre a carteira e compare com o objetivo de cada investimento.',
  Destination.protecao =>
    'Veja se os seguros cobrem quem depende de vocês e o que ainda falta.',
  Destination.contas =>
    'Contas, cartões e faturas ficam aqui. Aperte T para transferir entre '
        'contas.',
  Destination.agenda =>
    'Vencimentos de faturas, parcelas e renovações dos próximos dias.',
  Destination.relatorios =>
    'Compare períodos, veja a tendência por categoria e o resumo do ano.',
  Destination.categorias =>
    'Organize como os lançamentos são agrupados: crie, edite e reordene '
        'categorias e classificações.',
};
