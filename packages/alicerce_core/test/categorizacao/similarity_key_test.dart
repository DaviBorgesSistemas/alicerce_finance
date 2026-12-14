import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

import '../lancamentos/fixtures.dart';

void main() {
  group('SimilarityKey.of', () {
    test('usa o estabelecimento, sem acento nem diferença de maiúsculas', () {
      final key = SimilarityKey.of(
        transaction('a', cents: -2500, merchant: '  Padaria  Pão Quente '),
      );

      expect(
        key,
        const SimilarityKey(
          field: MatchField.merchant,
          pattern: 'padaria pao quente',
        ),
      );
    });

    test('sem estabelecimento, usa a descrição', () {
      final key = SimilarityKey.of(
        transaction('a', cents: -9900, description: 'Netflix'),
      );

      expect(
        key,
        const SimilarityKey(field: MatchField.description, pattern: 'netflix'),
      );
    });

    test('descrição de PIX ou transferência não serve de critério', () {
      expect(
        SimilarityKey.of(
          transaction('a', cents: -5000, description: 'PIX enviado'),
        ),
        isNull,
      );
      expect(
        SimilarityKey.of(
          transaction('b', cents: -5000, description: 'Transferência'),
        ),
        isNull,
      );
    });

    test('lançamento sem texto não tem chave', () {
      expect(SimilarityKey.of(transaction('a', cents: -100)), isNull);
    });

    test('transferência não tem chave', () {
      final transfer = transaction(
        'a',
        cents: -100000,
        merchant: 'Reserva',
        transferId: 't1',
      );

      expect(SimilarityKey.of(transfer), isNull);
    });
  });

  group('SimilarityKey.matches', () {
    test('chave de estabelecimento acha o mesmo estabelecimento', () {
      const key = SimilarityKey(
        field: MatchField.merchant,
        pattern: 'supermercado boa compra',
      );

      expect(
        key.matches(
          transaction('a', cents: -100, merchant: 'SUPERMERCADO Boa Compra'),
        ),
        isTrue,
      );
      expect(
        key.matches(transaction('b', cents: -100, merchant: 'Padaria')),
        isFalse,
      );
    });

    test('chave de descrição não pega lançamento que tem estabelecimento', () {
      const key = SimilarityKey(
        field: MatchField.description,
        pattern: 'netflix',
      );

      expect(
        key.matches(transaction('a', cents: -100, description: 'netflix')),
        isTrue,
      );
      expect(
        key.matches(
          transaction(
            'b',
            cents: -100,
            merchant: 'Loja',
            description: 'netflix',
          ),
        ),
        isFalse,
      );
    });

    test('transferência nunca é semelhante', () {
      const key = SimilarityKey(field: MatchField.merchant, pattern: 'reserva');

      expect(
        key.matches(
          transaction('a', cents: -100, merchant: 'Reserva', transferId: 't1'),
        ),
        isFalse,
      );
    });
  });
}
