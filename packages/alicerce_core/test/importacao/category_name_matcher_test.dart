import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  CategoryGroup makeGroup(String code, String name, CategoryGroupKind kind) =>
      CategoryGroup(
        id: 'g-$code',
        code: code,
        name: name,
        kind: kind,
        colorHex: '#000000',
      );

  final income = makeGroup('renda', 'Renda', CategoryGroupKind.income);
  final mandatory = makeGroup(
    'obrig',
    'Despesas obrigatórias',
    CategoryGroupKind.expense,
  );
  final optional = makeGroup(
    'naoobrig',
    'Despesas não obrigatórias',
    CategoryGroupKind.expense,
  );
  final tithe = makeGroup(
    'dizimo',
    'Dízimo e ofertas',
    CategoryGroupKind.expense,
  );
  final projects = makeGroup('projetos', 'Projetos', CategoryGroupKind.expense);
  final neutral = makeGroup(
    'neutra',
    'Classificação neutra',
    CategoryGroupKind.neutral,
  );

  Category category(
    String code,
    String name,
    CategoryGroup group, {
    bool isArchived = false,
  }) => Category(
    id: 'c-$code',
    code: code,
    name: name,
    group: group,
    isArchived: isArchived,
  );

  final categories = [
    category('renda', 'Renda', income),
    category('renda_conj', 'Renda cônjuge', income),
    category('saude', 'Saúde', mandatory),
    category('filhos', 'Filhos e família', mandatory),
    category('outros_nao', 'Outros', optional),
    category('viagens', 'Viagens', optional),
    category('proj_outros', 'Outros', projects),
    category('dizimo', 'Dízimo', tithe),
    category('ofertas', 'Ofertas', tithe),
    category('fatura', 'Pagamento fatura de cartão', neutral),
  ];

  String? codeOf({String? classification, String? name}) => matchCategoryByName(
    categories,
    classificationName: classification,
    categoryName: name,
  )?.code;

  test('mesmo nome, sem diferenciar acento, espaço nem maiúsculas', () {
    expect(
      codeOf(classification: 'Despesas obrigatórias', name: 'Saúde '),
      'saude',
    );
    expect(
      codeOf(classification: 'despesas obrigatorias', name: 'SAUDE'),
      'saude',
    );
  });

  test('categoria de mesmo nome em duas classificações vem da certa', () {
    expect(
      codeOf(classification: 'Despesas não obrigatórias', name: 'Outros '),
      'outros_nao',
    );
    expect(codeOf(classification: 'Projetos ', name: 'Outros'), 'proj_outros');
  });

  test('o apelido da planilha acha a categoria padrão', () {
    expect(
      codeOf(classification: 'Despesas não obrigatórias', name: 'Viagem'),
      'viagens',
    );
    expect(
      codeOf(classification: 'Despesas obrigatórias', name: 'Filhos'),
      'filhos',
    );
    expect(
      codeOf(classification: 'Neutra', name: 'Pagamento fatura do cartão '),
      'fatura',
    );
  });

  test('Renda 1 e Renda 2 viram as categorias de cada titular', () {
    expect(codeOf(classification: 'Renda 1'), 'renda');
    expect(codeOf(classification: 'Renda 2'), 'renda_conj');
  });

  test('classificação sem categoria usa a categoria de mesmo código', () {
    expect(codeOf(classification: 'Dízimo'), 'dizimo');
  });

  test('nome que não existe fica sem categoria', () {
    expect(
      codeOf(classification: 'Despesas obrigatórias', name: 'Inexistente'),
      isNull,
    );
    expect(codeOf(), isNull);
  });

  test('categoria arquivada não é escolhida', () {
    final archived = [category('saude', 'Saúde', mandatory, isArchived: true)];

    final match = matchCategoryByName(
      archived,
      classificationName: 'Despesas obrigatórias',
      categoryName: 'Saúde',
    );

    expect(match, isNull);
  });
}
