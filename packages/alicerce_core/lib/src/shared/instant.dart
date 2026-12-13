/// Instantes (`created_at`, `updated_at`, `deleted_at`) são gravados em
/// ISO-8601 UTC com milissegundos: `2026-12-13T14:05:00.000Z`.
///
/// Sempre o mesmo tamanho, então comparar o texto ordena pelo tempo.
String formatInstant(DateTime instant) {
  final utc = instant.toUtc();
  final withoutMicroseconds = DateTime.utc(
    utc.year,
    utc.month,
    utc.day,
    utc.hour,
    utc.minute,
    utc.second,
    utc.millisecond,
  );
  return withoutMicroseconds.toIso8601String();
}

/// Lê um instante gravado por [formatInstant].
DateTime parseInstant(String text) => DateTime.parse(text).toUtc();
