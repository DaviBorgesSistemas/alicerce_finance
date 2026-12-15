import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Junta várias fontes assíncronas: erro em qualquer uma vira erro; alguma
/// ainda sem dado, carregando; todas prontas, o resultado de [build].
///
/// O erro é lido por `hasError`, e não por `AsyncError`: enquanto o
/// Riverpod tenta de novo sozinho, a fonte fica "carregando com erro".
AsyncValue<R> whenAllLoaded<R>(
  List<AsyncValue<Object?>> sources,
  R Function() build,
) {
  for (final source in sources) {
    if (source.hasError) {
      return AsyncValue.error(source.error!, source.stackTrace!);
    }
  }
  if (sources.any((source) => !source.hasValue)) {
    return const AsyncValue.loading();
  }
  return AsyncValue.data(build());
}
