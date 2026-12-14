import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  test('grava a data como AAAA-MM-DD', () {
    expect(toStoredDate(DateTime(2026, 3, 7, 23, 59)), '2026-03-07');
  });

  test('lê de volta a data gravada', () {
    expect(parseStoredDate('2026-12-13'), DateTime(2026, 12, 13));
  });

  test('texto fora do formato é recusado', () {
    expect(() => parseStoredDate('13/12/2026'), throwsFormatException);
  });
}
