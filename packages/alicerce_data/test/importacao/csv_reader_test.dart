import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/src/importacao/csv_reader.dart';
import 'package:test/test.dart';

StatementReading readAccount(String text, {bool invertSigns = false}) =>
    readCsvStatement(text, isForCreditCard: false, invertSigns: invertSigns);

StatementReading readCard(String text) =>
    readCsvStatement(text, isForCreditCard: true);

void main() {
  test('Nubank (conta): saída negativa, identificador do banco', () {
    final reading = readAccount('''
Data,Valor,Identificador,Descrição
05/12/2026,-25.00,id-1,Compra no débito - Padaria Pão Quente
06/12/2026,3500.00,id-2,Transferência recebida - Ana
''');

    expect(reading.profileName, 'Nubank (conta)');
    final [padaria, transferencia] = reading.entries;
    expect(padaria.amount.cents, -2500);
    expect(padaria.externalId, 'id-1');
    expect(padaria.description, 'Compra no débito - Padaria Pão Quente');
    expect(transferencia.amount.cents, 350000);
  });

  test('Nubank (cartão): gasto positivo no arquivo vira saída', () {
    final reading = readCard('''
date,category,title,amount
2026-12-05,restaurante,Padaria Pão Quente,25.00
2026-12-06,,Pagamento recebido,-300.00
''');

    expect(reading.profileName, 'Nubank (cartão)');
    expect(reading.entries.map((entry) => entry.amount.cents), [-2500, 30000]);
    expect(reading.entries.first.date, DateTime(2026, 12, 5));
  });

  test(
    'C6 (conta): pula o título, junta título e descrição, entrada e saída',
    () {
      final reading = readAccount('''
Extrato conta corrente
Período: 01/12/2026 a 31/12/2026
Data Lançamento,Data Contábil,Título,Descrição,Entrada(R\$),Saída(R\$),Saldo do Dia(R\$)
05/12/2026,05/12/2026,Pix enviado,Padaria,0,25.00,975.00
06/12/2026,06/12/2026,Salário,Empresa X,3500.00,0,4475.00
''');

      expect(reading.profileName, 'C6 Bank (conta)');
      final [pix, salario] = reading.entries;
      expect(pix.description, 'Pix enviado - Padaria');
      expect(pix.amount.cents, -2500);
      expect(salario.amount.cents, 350000);
    },
  );

  test('C6 (cartão): usa o valor em reais, não o em dólar', () {
    final reading = readCard('''
Data de Compra;Nome no Cartão;Final do Cartão;Categoria;Descrição;Parcela;Valor (em US\$);Cotação (em R\$);Valor (em R\$)
05/12/2026;ANA;1234;Restaurante;Padaria;Única;0;0;25,90
''');

    expect(reading.profileName, 'C6 Bank (cartão)');
    expect(reading.entries.single.amount.cents, -2590);
  });

  test('Santander (conta): ponto e vírgula e valores com milhar', () {
    final reading = readAccount('''
Data;Histórico;Valor
05/12/2026;COMPRA CARTAO DEB PADARIA;-1.234,56
''');

    expect(reading.profileName, 'Santander (conta)');
    expect(reading.entries.single.amount.cents, -123456);
  });

  test('colunas desconhecidas caem no perfil genérico', () {
    final reading = readAccount('''
Data,Estabelecimento,Valor
2026-12-05,Padaria,-25.00
''');

    expect(reading.profileName, 'CSV genérico (conta)');
    expect(reading.entries.single.description, 'Padaria');
  });

  test('inverter sinais vira entradas em saídas', () {
    final reading = readAccount('''
Data,Valor,Identificador,Descrição
05/12/2026,-25.00,id-1,Padaria
''', invertSigns: true);

    expect(reading.entries.single.amount.cents, 2500);
  });

  test('linhas com problema viram avisos com o número da linha', () {
    final reading = readAccount('''
Data,Valor,Identificador,Descrição
31/02/2026,-25.00,id-1,Data que não existe
05/12/2026,abc,id-2,Valor que não existe
05/12/2026,0.00,id-3,Valor zero
06/12/2026,-10.00,id-4,Boa

''');

    expect(reading.entries.single.description, 'Boa');
    expect(reading.issues.map((issue) => issue.lineNumber), [2, 3, 4]);
    expect(reading.issues.first.message, contains('Data inválida'));
  });

  test('sem as colunas esperadas, o arquivo é recusado', () {
    expect(
      () => readAccount('Nome,Idade\nAna,30\n'),
      throwsA(isA<StatementFileUnrecognized>()),
    );
  });
}
