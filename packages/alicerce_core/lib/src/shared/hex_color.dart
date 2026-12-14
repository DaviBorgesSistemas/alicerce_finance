/// Cores escolhidas pelo usuário (contas, cartões, classificações) são
/// gravadas como texto `#rrggbb`.
bool isHexColor(String text) => _hexColor.hasMatch(text);

final _hexColor = RegExp(r'^#[0-9a-fA-F]{6}$');
