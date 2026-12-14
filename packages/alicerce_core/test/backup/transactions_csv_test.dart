import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  TransactionExportRow row({
    String merchant = 'Supermercado Boa Compra',
    String description = 'Compra do mês',
    int cents = -45990,
    String installment = '',
    List<String> tags = const [],
    String notes = '',
  }) => TransactionExportRow(
    date: DateTime(2026, 12, 3),
    merchant: merchant,
    description: description,
    categoryName: 'Mercado',
    groupName: 'Despesas obrigatórias',
    meansName: 'Nubank · Reserva',
    amount: Money.fromCents(cents),
    installmentLabel: installment,
    tags: tags,
    notes: notes,
  );

  List<String> lines(String csv) => csv.substring(1).trimRight().split('\r\n');

  test('começa com a marca de ordem de bytes e o cabeçalho', () {
    final csv = TransactionsCsv.build([]);

    expect(csv.startsWith('﻿'), isTrue);
    expect(
      lines(csv).single,
      'Data;Estabelecimento;Descrição;Categoria;Classificação;'
      'Conta ou cartão;Valor;Parcela;Tags;Observações',
    );
  });

  test(
    'um lançamento vira uma linha com data brasileira e valor com vírgula',
    () {
      final csv = TransactionsCsv.build([
        row(installment: '2/10', tags: ['Casa']),
      ]);

      expect(
        lines(csv)[1],
        '03/12/2026;Supermercado Boa Compra;Compra do mês;Mercado;'
        'Despesas obrigatórias;Nubank · Reserva;-459,90;2/10;Casa;',
      );
    },
  );

  test('valores pequenos mantêm os dois dígitos dos centavos', () {
    final csv = TransactionsCsv.build([row(cents: 5), row(cents: -100)]);

    expect(lines(csv)[1], contains(';0,05;'));
    expect(lines(csv)[2], contains(';-1,00;'));
  });

  test('texto com ponto e vírgula ou aspas fica entre aspas', () {
    final csv = TransactionsCsv.build([
      row(merchant: 'Padaria; Lanches', notes: 'disse "pão"'),
    ]);

    expect(lines(csv)[1], contains('"Padaria; Lanches"'));
    expect(lines(csv)[1], endsWith('"disse ""pão"""'));
  });

  test('descrição que parece fórmula vira texto, sem executar na planilha', () {
    final csv = TransactionsCsv.build([
      row(description: '=HYPERLINK("http://x")', merchant: '-PIX Fulano'),
    ]);

    expect(lines(csv)[1], contains(r"""'=HYPERLINK(""http://x"")"""));
    expect(lines(csv)[1], contains(";'-PIX Fulano;"));
  });

  test('o valor negativo não leva apóstrofo', () {
    final csv = TransactionsCsv.build([row()]);

    expect(lines(csv)[1], contains(';-459,90;'));
  });
}
