import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  test('tira acentos, maiúsculas e espaços repetidos', () {
    expect(normalizeForSearch('  Alimentação   e Pão '), 'alimentacao e pao');
  });
}
