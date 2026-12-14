/// Motivos para não conseguir ler um arquivo de extrato. A [message] já está
/// pronta para a tela.
sealed class StatementFileFailure implements Exception {
  const StatementFileFailure();

  String get message;

  @override
  String toString() => message;
}

final class StatementFileTooLarge extends StatementFileFailure {
  const StatementFileTooLarge({required this.limitMegabytes});

  final int limitMegabytes;

  @override
  String get message =>
      'O arquivo passa de $limitMegabytes MB. Exporte um período menor no '
      'site ou no app do banco.';
}

final class StatementFileNotSupported extends StatementFileFailure {
  const StatementFileNotSupported(this.fileName);

  final String fileName;

  @override
  String get message =>
      '"$fileName" não é um extrato que o Alicerce lê. Use um arquivo CSV ou '
      'OFX.';
}

final class StatementFileUnrecognized extends StatementFileFailure {
  const StatementFileUnrecognized(this.detail);

  final String detail;

  @override
  String get message => detail;
}
