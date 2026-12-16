import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  final now = DateTime(2026, 12, 16, 9);
  final familyCreatedAt = DateTime(2026, 1, 5);

  group('lembrete de backup', () {
    test('aparece quando o último backup tem mais de 30 dias', () {
      final settings = BackupSettings(lastBackupAt: DateTime(2026, 11, 10));

      expect(
        isBackupReminderDue(
          settings: settings,
          householdCreatedAt: familyCreatedAt,
          now: now,
        ),
        isTrue,
      );
    });

    test('não aparece com backup de 30 dias ou menos', () {
      final settings = BackupSettings(lastBackupAt: DateTime(2026, 11, 16, 9));

      expect(
        isBackupReminderDue(
          settings: settings,
          householdCreatedAt: familyCreatedAt,
          now: now,
        ),
        isFalse,
      );
    });

    test('sem nenhum backup, conta a partir da criação da família', () {
      const settings = BackupSettings();

      expect(
        isBackupReminderDue(
          settings: settings,
          householdCreatedAt: DateTime(2026, 12, 10),
          now: now,
        ),
        isFalse,
        reason: 'família nova não é cobrada no primeiro dia',
      );
      expect(
        isBackupReminderDue(
          settings: settings,
          householdCreatedAt: familyCreatedAt,
          now: now,
        ),
        isTrue,
      );
    });
  });

  group('cópia automática', () {
    test('desligada (sem pasta), nunca é devida', () {
      expect(
        isAutomaticCopyDue(settings: const BackupSettings(), now: now),
        isFalse,
      );
    });

    test('ligada e nunca feita, é devida', () {
      const settings = BackupSettings(automaticCopyFolder: r'D:\OneDrive');

      expect(isAutomaticCopyDue(settings: settings, now: now), isTrue);
    });

    test('é devida a partir de 7 dias desde a última cópia', () {
      final sixDaysAgo = BackupSettings(
        automaticCopyFolder: r'D:\OneDrive',
        lastAutomaticCopyAt: DateTime(2026, 12, 10, 9, 1),
      );
      final sevenDaysAgo = BackupSettings(
        automaticCopyFolder: r'D:\OneDrive',
        lastAutomaticCopyAt: DateTime(2026, 12, 9, 9),
      );

      expect(isAutomaticCopyDue(settings: sixDaysAgo, now: now), isFalse);
      expect(isAutomaticCopyDue(settings: sevenDaysAgo, now: now), isTrue);
    });

    test('um backup manual não adia a cópia automática', () {
      final settings = BackupSettings(
        automaticCopyFolder: r'D:\OneDrive',
        lastBackupAt: DateTime(2026, 12, 15),
        lastAutomaticCopyAt: DateTime(2026, 12, 1),
      );

      expect(isAutomaticCopyDue(settings: settings, now: now), isTrue);
    });
  });
}
