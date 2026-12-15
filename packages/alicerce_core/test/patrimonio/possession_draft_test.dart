import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  test('um bem com descrição e valor pode ser salvo', () {
    final draft = PossessionDraft(
      name: ' Apartamento ',
      value: const Money.fromCents(30000000),
    );

    expect(draft.isValid, isTrue);
    expect(draft.name, 'Apartamento');
  });

  test('sem descrição ou com valor negativo não salva', () {
    final draft = PossessionDraft(name: '', value: const Money.fromCents(-100));

    expect(draft.problems().keys, {
      PossessionField.name,
      PossessionField.value,
    });
  });

  test('tipo desconhecido gravado vale "outro bem"', () {
    expect(PossessionType.fromCode('imovel'), PossessionType.realEstate);
    expect(PossessionType.fromCode('barco'), PossessionType.other);
  });
}
