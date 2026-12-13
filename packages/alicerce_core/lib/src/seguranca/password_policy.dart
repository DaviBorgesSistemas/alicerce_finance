/// Regras da senha de abertura (docs/arquitetura/05-seguranca.md, 5.1).
abstract final class PasswordPolicy {
  static const minimumLength = 8;

  /// Motivo para recusar a senha, pronto para a tela; `null` se aceitável.
  static String? problemWith(String password) {
    if (password.length < minimumLength) {
      return 'Use pelo menos $minimumLength caracteres.';
    }
    if (password.trim().isEmpty) return 'A senha não pode ser só espaços.';
    return null;
  }

  /// Força estimada, para o medidor na criação da senha. Não bloqueia nada:
  /// só [problemWith] recusa.
  static PasswordStrength strengthOf(String password) {
    if (problemWith(password) != null) return PasswordStrength.weak;

    final characterKinds = [
      RegExp('[a-zà-ÿ]'),
      RegExp('[A-ZÀ-Þ]'),
      RegExp(r'\d'),
      RegExp(r'[^a-zA-Zà-ÿÀ-Þ\d]'),
    ].where((kind) => kind.hasMatch(password)).length;
    final points =
        (password.length >= 12 ? 2 : 1) +
        (password.length >= 16 ? 1 : 0) +
        (characterKinds >= 3 ? 1 : 0);

    return switch (points) {
      1 => PasswordStrength.fair,
      2 => PasswordStrength.good,
      _ => PasswordStrength.strong,
    };
  }
}

enum PasswordStrength {
  weak('Fraca'),
  fair('Razoável'),
  good('Boa'),
  strong('Forte');

  const PasswordStrength(this.label);

  /// Nome mostrado no medidor.
  final String label;
}
