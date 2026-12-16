/// Por que um arquivo de backup não pôde ser usado. A [message] já está
/// pronta para mostrar ao usuário.
sealed class BackupFailure implements Exception {
  const BackupFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// O arquivo não é um backup do Alicerce (ou está cortado ou corrompido).
final class UnreadableBackup extends BackupFailure {
  const UnreadableBackup()
    : super(
        'Este arquivo não é um backup do Alicerce, ou está incompleto. '
        'Escolha um arquivo "alicerce-backup-….json".',
      );
}

/// A senha do backup protegido não abriu o arquivo (ou o arquivo foi
/// alterado: o AES-GCM não distingue os dois casos).
final class WrongBackupPassword extends BackupFailure {
  const WrongBackupPassword()
    : super(
        'A senha não confere, ou o arquivo foi alterado. '
        'Verifique o Caps Lock e tente de novo.',
      );
}

/// O backup foi gerado por uma versão mais nova do Alicerce.
final class BackupFromNewerVersion extends BackupFailure {
  const BackupFromNewerVersion()
    : super(
        'Este backup foi feito por uma versão mais nova do Alicerce. '
        'Atualize o aplicativo e tente de novo.',
      );
}

/// O arquivo passa do tamanho aceito.
final class BackupTooLarge extends BackupFailure {
  const BackupTooLarge({required int limitMegabytes})
    : super(
        'O arquivo é grande demais para ser um backup do Alicerce '
        '(limite de $limitMegabytes MB).',
      );
}

/// O arquivo é um backup do Alicerce, mas os dados não fazem sentido juntos
/// (ex.: lançamento de uma conta que não existe). Nada é alterado.
final class InconsistentBackup extends BackupFailure {
  const InconsistentBackup()
    : super(
        'Os dados deste backup não são consistentes e não foram restaurados. '
        'Seus dados atuais continuam como estavam.',
      );
}
