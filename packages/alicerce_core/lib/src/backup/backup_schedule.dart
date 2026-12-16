/// Depois de tanto tempo sem backup, a tela Início avisa (Segurança 5.2).
const backupReminderInterval = Duration(days: 30);

/// De quanto em quanto tempo a cópia automática é gravada na pasta escolhida,
/// quando o app é aberto.
const automaticCopyInterval = Duration(days: 7);

/// Preferências e histórico de backup deste computador. Não são sincronizadas:
/// a pasta de uma máquina não existe na outra.
final class BackupSettings {
  const BackupSettings({
    this.automaticCopyFolder,
    this.lastBackupAt,
    this.lastAutomaticCopyAt,
  });

  /// Pasta da cópia automática; `null` = cópia automática desligada.
  final String? automaticCopyFolder;

  /// Último backup gravado, manual ou automático.
  final DateTime? lastBackupAt;

  /// Última cópia gravada na pasta automática.
  final DateTime? lastAutomaticCopyAt;

  bool get isAutomaticCopyEnabled => automaticCopyFolder != null;
}

/// O lembrete aparece quando o último backup passou de
/// [backupReminderInterval]. Sem nenhum backup ainda, conta a partir da
/// criação da família ([householdCreatedAt]), para não cobrar no primeiro dia.
bool isBackupReminderDue({
  required BackupSettings settings,
  required DateTime householdCreatedAt,
  required DateTime now,
}) {
  final reference = settings.lastBackupAt ?? householdCreatedAt;
  return now.difference(reference) > backupReminderInterval;
}

/// A cópia automática é gravada quando está ligada e a última passou de
/// [automaticCopyInterval] (ou nunca houve).
bool isAutomaticCopyDue({
  required BackupSettings settings,
  required DateTime now,
}) {
  if (!settings.isAutomaticCopyEnabled) return false;
  final lastCopy = settings.lastAutomaticCopyAt;
  return lastCopy == null || now.difference(lastCopy) >= automaticCopyInterval;
}
