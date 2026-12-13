import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  group('problemWith', () {
    test('recusa menos de 8 caracteres', () {
      expect(PasswordPolicy.problemWith('1234567'), isNotNull);
    });

    test('recusa senha só de espaços', () {
      expect(PasswordPolicy.problemWith('          '), isNotNull);
    });

    test('aceita 8 caracteres ou mais', () {
      expect(PasswordPolicy.problemWith('alicerce'), isNull);
    });
  });

  group('strengthOf', () {
    test('curta demais é fraca', () {
      expect(PasswordPolicy.strengthOf('abc'), PasswordStrength.weak);
    });

    test('8 letras minúsculas é razoável', () {
      expect(PasswordPolicy.strengthOf('alicerce'), PasswordStrength.fair);
    });

    test('12 caracteres é boa', () {
      expect(PasswordPolicy.strengthOf('casadafamilia'), PasswordStrength.good);
    });

    test('frase longa com tipos variados é forte', () {
      expect(
        PasswordPolicy.strengthOf('Ana e Davi 2026!'),
        PasswordStrength.strong,
      );
    });
  });
}
