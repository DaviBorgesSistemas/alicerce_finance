import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/src/importacao/ofx_reader.dart';
import 'package:test/test.dart';

const _sgml = '''
OFXHEADER:100
DATA:OFXSGML
VERSION:102
CHARSET:1252

<OFX>
<BANKMSGSRSV1>
<STMTTRNRS>
<STMTRS>
<BANKTRANLIST>
<STMTTRN>
<TRNTYPE>DEBIT
<DTPOSTED>20261205120000[-3:BRT]
<TRNAMT>-25.00
<FITID>fit-1
<MEMO>PADARIA   PAO QUENTE
</STMTTRN>
<STMTTRN>
<TRNTYPE>CREDIT
<DTPOSTED>20261206
<TRNAMT>3500,50
<FITID>fit-2
<NAME>SALARIO
</STMTTRN>
</BANKTRANLIST>
</STMTRS>
</STMTTRNRS>
</BANKMSGSRSV1>
</OFX>
''';

const _xml = '''<?xml version="1.0" encoding="UTF-8"?>
<OFX><CREDITCARDMSGSRSV1><CCSTMTTRNRS><CCSTMTRS><BANKTRANLIST>
<STMTTRN><TRNTYPE>DEBIT</TRNTYPE><DTPOSTED>20261210</DTPOSTED><TRNAMT>-89.90</TRNAMT><FITID>cc-1</FITID><MEMO>Loja &amp; Cia</MEMO></STMTTRN>
</BANKTRANLIST></CCSTMTRS></CCSTMTTRNRS></CREDITCARDMSGSRSV1></OFX>''';

void main() {
  test('lê OFX 1.x (SGML): data, valor, id e descrição', () {
    final reading = readOfxStatement(_sgml);

    expect(reading.source, StatementSource.ofx);
    expect(reading.issues, isEmpty);
    expect(reading.entries, hasLength(2));
    final [padaria, salario] = reading.entries;
    expect(padaria.date, DateTime(2026, 12, 5));
    expect(padaria.amount.cents, -2500);
    expect(padaria.externalId, 'fit-1');
    expect(padaria.description, 'PADARIA PAO QUENTE');
    expect(salario.amount.cents, 350050);
    expect(salario.description, 'SALARIO');
  });

  test('lê OFX 2.x (XML) de cartão e decodifica &amp;', () {
    final reading = readOfxStatement(_xml);

    final [loja] = reading.entries;
    expect(loja.amount.cents, -8990);
    expect(loja.description, 'Loja & Cia');
    expect(loja.date, DateTime(2026, 12, 10));
  });

  test('inverter sinais troca saída por entrada', () {
    final reading = readOfxStatement(_xml, invertSigns: true);

    expect(reading.entries.single.amount.cents, 8990);
  });

  test('lançamento com problema vira aviso com o número da linha', () {
    const text = '''
<OFX>
<STMTTRN>
<DTPOSTED>20261205
<TRNAMT>0.00
<FITID>a
</STMTTRN>
<STMTTRN>
<DTPOSTED>sem-data
<TRNAMT>-5.00
<FITID>b
</STMTTRN>
</OFX>''';

    final reading = readOfxStatement(text);

    expect(reading.entries, isEmpty);
    expect(reading.issues.map((issue) => issue.lineNumber), [2, 7]);
    expect(reading.issues.first.message, 'Valor zero ignorado.');
    expect(reading.issues.last.message, 'Data inválida.');
  });

  test('texto que não é OFX é recusado', () {
    expect(
      () => readOfxStatement('Data,Valor\n05/12/2026,10'),
      throwsA(isA<StatementFileUnrecognized>()),
    );
  });

  test('o período vai da primeira à última data', () {
    final period = readOfxStatement(_sgml).period!;

    expect(period.$1, DateTime(2026, 12, 5));
    expect(period.$2, DateTime(2026, 12, 6));
  });

  test('cartão: lê o período e o saldo da fatura', () {
    final period = readOfxStatement('''
<OFX><CCSTMTRS><BANKTRANLIST>
<DTSTART>20261210000000[-3:BRT]</DTSTART>
<DTEND>20270110000000[-3:BRT]</DTEND>
</BANKTRANLIST>
<LEDGERBAL><BALAMT>-1309.19</BALAMT></LEDGERBAL></CCSTMTRS></OFX>
''').cardPeriod!;

    expect(period.firstDay, DateTime(2026, 12, 10));
    expect(period.lastDay, DateTime(2027, 1, 10));
    expect(period.balanceDue?.cents, 130919);
    expect(readOfxStatement(_sgml).cardPeriod, isNull);
  });

  test('compra e IOF com o mesmo id do banco ficam com ids diferentes', () {
    String transaction(String amount, String memo) =>
        '<STMTTRN><DTPOSTED>20261212</DTPOSTED><TRNAMT>$amount</TRNAMT>'
        '<FITID>id-1</FITID><MEMO>$memo</MEMO></STMTTRN>';
    final reading = readOfxStatement(
      '<OFX>${transaction('-4.00', 'IOF')}${transaction('-114.40', 'Claude')}'
      '${transaction('-4.00', 'IOF')}</OFX>',
    );

    expect(reading.entries.map((entry) => entry.externalId), [
      'id-1',
      'id-1#2',
      'id-1',
    ]);
  });
}
