/// Classe do produto financeiro (CDB, fundo, ações...).
///
/// O [label] é o texto gravado em `investments.asset_class`.
enum AssetClass {
  cdb('CDB'),
  lciLca('LCI/LCA'),
  treasuryBond('Título público'),
  fund('Fundo'),
  stocks('Ações'),
  realEstateFund('FII'),
  etf('ETF'),
  pension('Previdência'),
  crypto('Cripto'),
  savings('Poupança'),
  other('Outro');

  const AssetClass(this.label);

  final String label;

  /// A classe do texto gravado; texto desconhecido vale [other].
  static AssetClass fromLabel(String label) => values.firstWhere(
    (assetClass) => assetClass.label == label,
    orElse: () => other,
  );
}
