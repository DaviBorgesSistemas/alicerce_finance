import 'dart:typed_data';

import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:alicerce_data/src/importacao/spreadsheet_reader.dart';
import 'package:test/test.dart';

import 'xlsx_fixture.dart';

void main() {
  // Números de série do Excel: 46327 = 01/11/2026.
  const november1 = 46327;
  const november5 = 46331;

  const monthHeader = {
    'A': 'Classificação',
    'B': 'Categoria',
    'C': 'Subcategoria',
    'D': 'Data',
    'E': 'Estabelecimento',
    'F': 'Descrição ',
    'G': 'Meio de pagamento',
    'H': 'Tag',
    'I': 'Valor',
  };
  const incomeHeader = {
    'A': 'Classificação',
    'B': 'Subcategoria',
    'C': 'Data',
    'D': 'Estabelecimento',
    'E': 'Descrição ',
    'F': 'Valor',
  };

  StatementReading read(
    List<FixtureSheet> sheets, {
    bool invertSigns = false,
  }) => readSpreadsheetStatement(buildXlsx(sheets), invertSigns: invertSigns);

  test('despesa da planilha, escrita sem sinal, vira saída', () {
    final reading = read([
      const FixtureSheet('Lançamentos - nov', [
        monthHeader,
        {
          'A': 'Despesas obrigatórias',
          'B': 'Casa',
          'C': 'Telefone Davi',
          'D': november1,
          'E': 'TIM',
          'F': 'Telefone',
          'G': 'pix',
          'H': 'Fixas',
          'I': 47.99,
        },
      ]),
    ]);

    final entry = reading.entries.single;
    expect(entry.amount.cents, -4799);
    expect(entry.date, DateTime(2026, 11, 1));
    expect(entry.merchant, 'TIM');
    expect(entry.description, 'Telefone');
    expect(entry.tagName, 'Fixas');
    expect(entry.classificationName, 'Despesas obrigatórias');
    expect(entry.categoryName, 'Casa');
    expect(reading.source, StatementSource.spreadsheet);
  });

  test('sem descrição, a subcategoria serve de descrição', () {
    final reading = read([
      const FixtureSheet('Lançamentos - nov', [
        monthHeader,
        {
          'A': 'Despesas obrigatórias',
          'B': 'Casa',
          'C': 'Água ',
          'D': november1,
          'I': 165.66,
        },
      ]),
    ]);

    expect(reading.entries.single.description, 'Água');
  });

  test('renda entra positiva e reembolso da classificação neutra também', () {
    final reading = read([
      const FixtureSheet('Lançamentos - nov', [
        monthHeader,
        {'A': 'Renda 1', 'D': november1, 'F': 'Bônus', 'I': 100},
        {
          'A': 'Neutra',
          'B': 'Reembolso',
          'D': november1,
          'F': 'Viagem',
          'I': 50,
        },
        {
          'A': 'Neutra',
          'B': 'Pagamento fatura do cartão',
          'D': november1,
          'F': 'Fatura',
          'I': 30,
        },
      ]),
    ]);

    expect(reading.entries.map((entry) => entry.amount.cents), [
      10000,
      5000,
      -3000,
    ]);
  });

  test('aba Geral: linhas sem classificação nem data repetem as de cima e a '
      'lista termina em "Metas"', () {
    final reading = read([
      const FixtureSheet('Geral', [
        incomeHeader,
        {
          'A': 'Renda 1',
          'B': 'Salário',
          'C': november1,
          'E': 'Ana',
          'F': 4632.95,
        },
        {'F': 8000},
        {'E': 'vale alimentação'},
        {'A': 'Metas'},
        {'A': 'Despesas obrigatórias', 'B': '9222.6'},
      ]),
    ]);

    expect(reading.entries.map((entry) => entry.amount.cents), [
      463295,
      800000,
    ]);
    final second = reading.entries.last;
    expect(second.date, DateTime(2026, 11, 1));
    expect(second.classificationName, 'Renda 1');
    expect(second.description, 'Salário');
    expect(reading.issues.map((issue) => issue.lineNumber), [4]);
  });

  test('linha com texto e sem valor é avisada com o número da linha; linha '
      'em branco não', () {
    final reading = read([
      const FixtureSheet('Lançamentos - nov', [
        monthHeader,
        {'A': 'Despesas obrigatórias', 'B': 'Mercado', 'D': november1},
        <String, Object>{},
        {'A': 'Despesas obrigatórias', 'B': 'Casa', 'D': november1, 'I': 10},
      ]),
    ]);

    expect(reading.entries, hasLength(1));
    expect(reading.issues.single.lineNumber, 2);
    expect(reading.issues.single.message, contains('sem valor'));
    expect(reading.issues.single.message, contains('Lançamentos - nov'));
  });

  test('valor que não é número e data inválida são avisados', () {
    final reading = read([
      const FixtureSheet('Lançamentos - nov', [
        monthHeader,
        {'A': 'Despesas obrigatórias', 'D': november1, 'I': 'abc'},
        {'A': 'Despesas obrigatórias', 'I': 20},
        {'A': 'Despesas obrigatórias', 'D': '31/02/2026', 'I': 20},
      ]),
    ]);

    expect(reading.entries, isEmpty);
    expect(reading.issues.map((issue) => issue.lineNumber), [2, 3, 4]);
    expect(reading.issues[1].message, contains('R\$ 20,00'));
  });

  test('data escrita como texto 13/11/2026 é aceita', () {
    final reading = read([
      const FixtureSheet('Lançamentos - nov', [
        monthHeader,
        {'A': 'Despesas obrigatórias', 'D': '13/11/2026', 'I': 20},
      ]),
    ]);

    expect(reading.entries.single.date, DateTime(2026, 11, 13));
  });

  test('aba com datas de outro mês não é importada e o motivo aparece', () {
    final reading = read([
      const FixtureSheet('Lançamentos - nov', [
        monthHeader,
        {'A': 'Despesas obrigatórias', 'D': november5, 'I': 10},
      ]),
      const FixtureSheet('Lançamentos - jan', [
        monthHeader,
        {'A': 'Despesas obrigatórias', 'D': november5, 'I': 10},
      ]),
    ]);

    expect(reading.entries, hasLength(1));
    expect(reading.profileName, isNot(contains('jan')));
    expect(reading.issues.single.message, contains('Lançamentos - jan'));
    expect(reading.issues.single.message, contains('05/11/2026'));
  });

  test('abas que não são lançamentos são ignoradas', () {
    final reading = read([
      const FixtureSheet('Análises', [
        {'A': 'qualquer coisa', 'I': 10},
      ]),
      const FixtureSheet('Lançamentos - nov', [
        monthHeader,
        {'A': 'Despesas obrigatórias', 'D': november1, 'I': 10},
      ]),
    ]);

    expect(reading.entries, hasLength(1));
    expect(reading.issues, isEmpty);
  });

  test('"Inverter sinais" vira o sinal de todos os valores', () {
    final reading = read([
      const FixtureSheet('Lançamentos - nov', [
        monthHeader,
        {'A': 'Despesas obrigatórias', 'D': november1, 'I': 10},
      ]),
    ], invertSigns: true);

    expect(reading.entries.single.amount.cents, 1000);
  });

  test('planilha sem as abas do Financeiro é recusada com explicação', () {
    expect(
      () => read([
        const FixtureSheet('Outra', [
          {'A': 'x'},
        ]),
      ]),
      throwsA(isA<StatementFileUnrecognized>()),
    );
  });

  test('arquivo .xlsx corrompido é recusado com explicação', () {
    expect(
      () => readSpreadsheetStatement(Uint8List.fromList([1, 2, 3])),
      throwsA(isA<StatementFileUnrecognized>()),
    );
  });

  test('o leitor de arquivos reconhece a extensão .xlsx', () {
    final reading = const FileStatementReader().read(
      buildXlsx([
        const FixtureSheet('Lançamentos - nov', [
          monthHeader,
          {'A': 'Despesas obrigatórias', 'D': november1, 'I': 10},
        ]),
      ]),
      fileName: 'Financeiro 2026.xlsx',
      isForCreditCard: false,
    );

    expect(reading.source, StatementSource.spreadsheet);
    expect(reading.entries, hasLength(1));
  });

  test('linha sem classificação com um banco cita a conta dela', () {
    final reading = read([
      const FixtureSheet('Lançamentos - nov', [
        monthHeader,
        {'D': november1, 'E': 'Nubanck ', 'F': 'Ana', 'I': 1553.79},
        {'D': november5, 'E': 'C6', 'F': 'Davi', 'I': 1727.77},
        {'D': november5, 'E': 'Nubank', 'F': 'Ana', 'I': 10},
        {'D': november5, 'E': 'Amazon', 'F': 'celular', 'I': 189.48},
        {
          'A': 'Financiamento',
          'D': november5,
          'E': 'Caixa',
          'F': 'Parcela',
          'I': 900,
        },
      ]),
    ]);

    expect(reading.accountHints, {
      const StatementAccountHint(institution: 'Nubank', holderName: 'Ana'),
      const StatementAccountHint(institution: 'C6 Bank', holderName: 'Davi'),
    });
    expect(reading.entriesWithoutAccountCount, 2);
  });
}
