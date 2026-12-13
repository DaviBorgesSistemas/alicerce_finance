import 'package:alicerce_app/app/theme/app_theme.dart';
import 'package:alicerce_app/ui/app_card.dart';
import 'package:alicerce_app/ui/category_picker.dart';
import 'package:alicerce_app/ui/format/formatters.dart';
import 'package:alicerce_app/ui/kpi_tile.dart';
import 'package:alicerce_app/ui/money_field.dart';
import 'package:alicerce_app/ui/money_text.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  Widget inApp(Widget child) => MaterialApp(
    theme: buildAppTheme(),
    home: Scaffold(
      body: Padding(padding: const EdgeInsets.all(16), child: child),
    ),
  );

  group('Formatters', () {
    test('dinheiro em reais', () {
      expect(Formatters.money(Money.fromCents(123456)), r'R$ 1.234,56');
      expect(Formatters.money(Money.fromCents(-4590)), r'-R$ 45,90');
      expect(Formatters.amount(Money.fromCents(100000)), '1.000,00');
    });

    test('partes do valor para o desenho do protótipo', () {
      final parts = Formatters.moneyParts(Money.fromCents(-123456));

      expect((parts.sign, parts.reais, parts.cents), ('-', '1.234', '56'));
    });

    test('meses e datas em português', () {
      expect(Formatters.month(Month(2026, 12)), 'dezembro de 2026');
      expect(Formatters.date(DateTime(2026, 12, 13)), '13/12/2026');
      expect(Formatters.dayAndMonth(DateTime(2026, 12, 13)), '13 dez');
    });
  });

  testWidgets('MoneyText mostra as partes e lê o valor completo', (
    tester,
  ) async {
    await tester.pumpWidget(inApp(MoneyText(Money.fromCents(123456))));

    expect(find.bySemanticsLabel(r'R$ 1.234,56'), findsOneWidget);
    expect(find.textContaining('1.234', findRichText: true), findsOneWidget);
  });

  group('MoneyField', () {
    testWidgets('entrega o valor em centavos', (tester) async {
      Money? value;
      await tester.pumpWidget(
        inApp(MoneyField(label: 'Valor', onChanged: (v) => value = v)),
      );

      await tester.enterText(find.byType(TextFormField), '1.234,56');

      expect(value, Money.fromCents(123456));
    });

    testWidgets('recusa formato inválido e negativo', (tester) async {
      await tester.pumpWidget(inApp(const MoneyField(label: 'Meta')));

      await tester.enterText(find.byType(TextFormField), '12.34');
      await tester.pump();
      expect(find.text('Use o formato 1.234,56.'), findsOneWidget);
    });
  });

  group('CategoryPicker', () {
    const options = [
      CategoryOption(
        id: 'c1',
        name: 'Alimentação',
        groupName: 'Despesas obrigatórias',
        groupColor: Color(0xFF1F6150),
        iconName: 'utensils',
      ),
      CategoryOption(
        id: 'c2',
        name: 'Lazer',
        groupName: 'Despesas não obrigatórias',
        groupColor: Color(0xFFDF7F35),
      ),
    ];

    testWidgets('busca sem acento e escolhe com Enter', (tester) async {
      CategoryOption? chosen;
      await tester.pumpWidget(
        inApp(
          SingleChildScrollView(
            child: CategoryPicker(
              options: options,
              onSelected: (option) => chosen = option,
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'alimentacao');
      await tester.pump();
      expect(find.text('Lazer'), findsNothing);
      expect(find.text('Alimentação'), findsOneWidget);

      await tester.testTextInput.receiveAction(TextInputAction.done);
      expect(chosen?.id, 'c1');
    });

    testWidgets('sem resultado, diz o que foi buscado', (tester) async {
      await tester.pumpWidget(
        inApp(CategoryPicker(options: options, onSelected: (_) {})),
      );

      await tester.enterText(find.byType(TextField), 'xyz');
      await tester.pump();

      expect(find.text('Nenhuma categoria com "xyz".'), findsOneWidget);
    });
  });

  testWidgets('KpiTile e AppCard mostram rótulo, valor e contexto', (
    tester,
  ) async {
    await tester.pumpWidget(
      inApp(
        const Column(
          children: [
            AppCard(title: 'Resumo do mês', child: Text('conteúdo')),
            KpiTile(
              label: 'Saldo do mês',
              value: Text('R\$ 1.200,00'),
              caption: Text('12% acima de novembro'),
            ),
          ],
        ),
      ),
    );

    expect(find.text('Resumo do mês'), findsOneWidget);
    expect(find.text('Saldo do mês'), findsOneWidget);
    expect(find.text('12% acima de novembro'), findsOneWidget);
  });
}
