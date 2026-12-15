/// De onde vem uma parte dos ativos da família (PAT-06), na ordem da rosca.
enum NetWorthComponent {
  investments('Investimentos'),
  accounts('Saldo em conta'),
  realEstate('Imóveis'),
  vehicles('Veículos'),
  otherPossessions('Outros bens');

  const NetWorthComponent(this.label);

  final String label;
}
