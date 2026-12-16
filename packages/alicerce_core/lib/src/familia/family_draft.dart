/// O que a família informa na primeira execução: o nome da família, os
/// titulares (adultos) e os dependentes.
final class FamilyDraft {
  FamilyDraft({
    required String householdName,
    required List<String> holders,
    List<String> dependents = const [],
  }) : householdName = householdName.trim(),
       holders = _cleanNames(holders),
       dependents = _cleanNames(dependents);

  final String householdName;
  final List<String> holders;
  final List<String> dependents;

  /// Por que [name] não serve de nome da família, pronto para a tela; `null`
  /// se serve.
  static String? householdNameProblem(String name) =>
      name.trim().isEmpty ? 'Dê um nome para a família.' : null;

  /// Problemas que impedem criar a família, prontos para a tela.
  /// Lista vazia = pode criar.
  List<String> problems() {
    final allNames = [...holders, ...dependents].map((n) => n.toLowerCase());
    final nameProblem = householdNameProblem(householdName);
    return [
      ?nameProblem,
      if (holders.isEmpty) 'Cadastre pelo menos um titular.',
      if (allNames.toSet().length != allNames.length)
        'Há nomes repetidos; use apelidos para diferenciar.',
    ];
  }

  /// Nomes sem espaços sobrando e sem campos deixados em branco.
  static List<String> _cleanNames(List<String> names) => [
    for (final name in names)
      if (name.trim().isNotEmpty) name.trim(),
  ];
}
