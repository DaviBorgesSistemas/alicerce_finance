/// Prioridade de um projeto de vida (FUT-09). O [code] é o texto gravado em
/// `projects.priority`.
enum ProjectPriority {
  essential('essencial', 'Essencial'),
  wish('desejo', 'Desejo'),
  dream('sonho', 'Sonho');

  const ProjectPriority(this.code, this.label);

  final String code;
  final String label;

  /// A prioridade do texto gravado; texto desconhecido vale [essential].
  static ProjectPriority fromCode(String code) => values.firstWhere(
    (priority) => priority.code == code,
    orElse: () => essential,
  );
}
