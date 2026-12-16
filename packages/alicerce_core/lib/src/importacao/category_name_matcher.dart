import '../categorias/category.dart';
import '../shared/search_text.dart';

/// Acha a categoria do Alicerce que corresponde aos nomes escritos num
/// arquivo (a planilha do usuário), ou `null` se nenhuma bate.
///
/// Os nomes da planilha nem sempre são os das categorias padrão ("Viagem",
/// "Renda 1", "Pagamento fatura do cartão"). Por isso a busca tenta, em ordem:
/// 1. o apelido conhecido (nomes da planilha → código da categoria padrão),
///    que vale mesmo se a família renomeou a categoria, pois o código não muda;
/// 2. o mesmo nome, sem diferenciar acento nem maiúsculas, dentro da
///    classificação;
/// 3. se o arquivo não traz categoria, a categoria de mesmo código da
///    classificação (ex.: "Dízimo" → categoria Dízimo).
///
/// Categorias arquivadas não entram.
Category? matchCategoryByName(
  Iterable<Category> categories, {
  String? classificationName,
  String? categoryName,
}) {
  final classification = _key(classificationName);
  final category = _key(categoryName);
  final candidates = [
    for (final candidate in categories)
      if (!candidate.isArchived) candidate,
  ];

  final groupCode = _groupCodeByName[classification];
  final inGroup = [
    for (final candidate in candidates)
      if (classification.isEmpty ||
          _isInGroup(candidate, groupCode, classification))
        candidate,
  ];

  final aliasCode =
      _categoryCodeByName['$classification/$category'] ??
      _categoryCodeByName[category];
  if (aliasCode != null) {
    final byCode = _firstWhereOrNull(
      inGroup,
      (candidate) => candidate.code == aliasCode,
    );
    if (byCode != null) return byCode;
  }
  if (category.isNotEmpty) {
    final byName = _firstWhereOrNull(
      inGroup,
      (candidate) => _key(candidate.name) == category,
    );
    if (byName != null) return byName;
  }
  if (category.isEmpty && groupCode != null) {
    return _firstWhereOrNull(
      inGroup,
      (candidate) => candidate.code == groupCode,
    );
  }
  return null;
}

/// O [name] é o de uma classificação (a da planilha ou uma das [categories])?
bool isClassificationName(Iterable<Category> categories, String name) {
  final key = _key(name);
  if (key.isEmpty) return false;
  return _groupCodeByName.containsKey(key) ||
      categories.any((category) => _key(category.group.name) == key);
}

bool _isInGroup(Category category, String? groupCode, String groupName) =>
    (groupCode != null && category.group.code == groupCode) ||
    _key(category.group.name) == groupName;

Category? _firstWhereOrNull(
  Iterable<Category> categories,
  bool Function(Category category) test,
) {
  for (final category in categories) {
    if (test(category)) return category;
  }
  return null;
}

String _key(String? text) => normalizeForSearch(text ?? '');

/// Nome da classificação na planilha → código da classificação padrão.
const _groupCodeByName = {
  'renda': 'renda',
  'renda 1': 'renda',
  'renda 2': 'renda',
  'despesas obrigatorias': 'obrig',
  'despesas nao obrigatorias': 'naoobrig',
  'dizimo': 'dizimo',
  'empresas e autonomo': 'empresa',
  'empresa e autonomo': 'empresa',
  'financiamento': 'financ',
  'financiamentos': 'financ',
  'dividas': 'dividas',
  'projetos': 'projetos',
  'investimentos': 'invest',
  'neutra': 'neutra',
  'classificacao neutra': 'neutra',
};

/// Nome da categoria na planilha → código da categoria padrão. A chave
/// `classificação/categoria` vale só naquela classificação (a planilha chama
/// de "Renda 1" tanto a classificação quanto a categoria).
const _categoryCodeByName = {
  'renda 1/': 'renda',
  'renda 1/renda 1': 'renda',
  'renda 2/': 'renda_conj',
  'renda 2/renda 2': 'renda_conj',
  'outras fontes de renda': 'renda_outras',
  'casa de veraneio': 'veraneio',
  'cuidados pessoais': 'cuidados',
  'despesas medicas': 'medicas',
  'filhos': 'filhos',
  'impostos e taxas': 'impostos',
  'prestadores de servico': 'prestadores',
  'prestadores de servicos': 'prestadores',
  'servicos financeiros': 'servfin',
  'assinaturas e servicos': 'assinaturas',
  'presentes e doacoes': 'presentes',
  'tarifas bancarias': 'tarifas',
  'viagem': 'viagens',
  'ferramentas': 'emp_ferr',
  'ferramentoas': 'emp_ferr',
  'financiamento imobiliario': 'fin_imovel',
  'financiamento veiculo': 'fin_veiculo',
  'divida e emprestimos': 'dividas',
  'dividas e emprestimos': 'dividas',
  'aplicacao em investimentos': 'aplicacao',
  'despesas reembolsaveis': 'reembolsaveis',
  'pagamento fatura do cartao': 'fatura',
  'pagamento fatura de cartao': 'fatura',
  'reembolso': 'reembolsos',
  'resgate de investimentos': 'resgate',
};
