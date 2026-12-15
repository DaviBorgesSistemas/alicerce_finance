/// Em quanto tempo o dinheiro volta para a conta depois de um resgate.
///
/// O [label] é o texto gravado em `investments.liquidity`.
enum Liquidity {
  daily('Diária'),
  nextBusinessDay('D+1'),
  thirtyDays('D+30'),
  atMaturity('No vencimento'),
  notApplicable('—');

  const Liquidity(this.label);

  final String label;

  /// A liquidez do texto gravado; texto desconhecido vale [notApplicable].
  static Liquidity fromLabel(String label) => values.firstWhere(
    (liquidity) => liquidity.label == label,
    orElse: () => notApplicable,
  );
}
