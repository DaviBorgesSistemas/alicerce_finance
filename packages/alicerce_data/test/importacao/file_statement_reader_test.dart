import 'dart:convert';
import 'dart:typed_data';

import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:test/test.dart';

void main() {
  const reader = FileStatementReader();

  StatementReading read(Uint8List bytes, String fileName) =>
      reader.read(bytes, fileName: fileName, isForCreditCard: false);

  Uint8List bytesOf(String text) => Uint8List.fromList(utf8.encode(text));

  test('escolhe o leitor pela extensão, sem diferenciar maiúsculas', () {
    final csv = read(
      bytesOf('Data,Valor,Identificador,Descrição\n05/12/2026,-5.00,a,Café\n'),
      'EXTRATO.CSV',
    );
    final ofx = read(
      bytesOf('<OFX><STMTTRN><DTPOSTED>20261205<TRNAMT>-5.00</STMTTRN></OFX>'),
      'extrato.ofx',
    );

    expect(csv.source, StatementSource.csv);
    expect(ofx.source, StatementSource.ofx);
  });

  test('arquivo de outro tipo é recusado', () {
    expect(
      () => read(bytesOf('qualquer coisa'), 'extrato.pdf'),
      throwsA(isA<StatementFileNotSupported>()),
    );
  });

  test('arquivo acima de 10 MB é recusado', () {
    expect(
      () => read(Uint8List(maxStatementBytes + 1), 'extrato.csv'),
      throwsA(isA<StatementFileTooLarge>()),
    );
  });

  test('lê Latin-1 e tira o BOM do UTF-8', () {
    final latin = Uint8List.fromList(
      latin1.encode(
        'Data,Valor,Identificador,Descrição\n05/12/2026,-5.00,a,Pão\n',
      ),
    );
    final withBom = Uint8List.fromList([
      0xEF,
      0xBB,
      0xBF,
      ...utf8.encode(
        'Data,Valor,Identificador,Descrição\n05/12/2026,-5.00,a,Pão\n',
      ),
    ]);

    expect(read(latin, 'a.csv').entries.single.description, 'Pão');
    expect(read(withBom, 'a.csv').entries.single.description, 'Pão');
  });

  test('a impressão digital é a mesma para o mesmo conteúdo', () {
    final a = statementFileSha256(bytesOf('abc'));

    expect(a, statementFileSha256(bytesOf('abc')));
    expect(a, isNot(statementFileSha256(bytesOf('abd'))));
    expect(a, hasLength(64));
  });

  test('fatura do Nubank em CSV: o nome do arquivo diz o vencimento', () {
    StatementReading readNamed(String fileName) =>
        const FileStatementReader().read(
          Uint8List.fromList(
            utf8.encode(
              'date,title,amount\n'
              '2026-12-11,Pagamento recebido,"- 1.180,85"\n'
              '2026-12-08,Loja - Parcela 2/2,"78,47"\n',
            ),
          ),
          fileName: fileName,
          isForCreditCard: true,
        );
    const billingDays = BillingDays(closingDay: 8, dueDay: 15);

    final reading = readNamed('Nubank_2027-01-15 (1).csv');

    expect(reading.entries.map((entry) => entry.amount.cents), [118085, -7847]);
    expect(reading.cardPeriod?.statementMonthFor(billingDays), Month(2027, 1));
    expect(readNamed('fatura.csv').cardPeriod, isNull);
  });
}
