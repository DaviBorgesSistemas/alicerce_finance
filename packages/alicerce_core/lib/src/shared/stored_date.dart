/// Datas sem hora são gravadas como `AAAA-MM-DD` (`2026-12-13`).
///
/// Sempre o mesmo tamanho, então comparar o texto ordena pela data.
String toStoredDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// Lê uma data gravada por [toStoredDate], como data local sem hora.
/// Lança [FormatException] se o texto não estiver no formato.
DateTime parseStoredDate(String text) {
  final match = _storedDate.firstMatch(text);
  if (match == null) throw FormatException('Data inválida', text);
  return DateTime(
    int.parse(match.group(1)!),
    int.parse(match.group(2)!),
    int.parse(match.group(3)!),
  );
}

/// Só o dia, sem hora: para comparar datas de lançamentos.
DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

final _storedDate = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');
