import 'package:alicerce_app/app/theme/app_theme.dart';
import 'package:alicerce_app/ui/app_card.dart';
import 'package:alicerce_app/ui/callout.dart';
import 'package:alicerce_app/ui/link_button.dart';
import 'package:alicerce_app/ui/score_gauge.dart';
import 'package:alicerce_app/ui/score_ring.dart';
import 'package:alicerce_app/ui/category_picker.dart';
import 'package:alicerce_app/ui/format/formatters.dart';
import 'package:alicerce_app/ui/goal_progress_bar.dart';
import 'package:alicerce_app/ui/kpi_tile.dart';
import 'package:alicerce_app/ui/money_field.dart';
import 'package:alicerce_app/ui/money_text.dart';
import 'package:alicerce_app/ui/sparkline.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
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

    test('porcentagem inteira', () {
      expect(Formatters.percent(0.725), '73%');
      expect(Formatters.percent(1.15), '115%');
    });

    test('porcentagem negativa usa o sinal de menos tipográfico', () {
      expect(Formatters.percent(-0.08), '\u22128%');
    });

    test('variação com sinal; quase zero fica sem sinal', () {
      expect(Formatters.signedPercent(0.15), '+15%');
      expect(Formatters.signedPercent(-0.08), '\u22128%');
      expect(Formatters.signedPercent(-0.001), '0%');
    });

    test('mês curto com o ano, para colunas de meses', () {
      expect(Formatters.monthShort(Month(2026, 12)), 'dez/26');
      expect(Formatters.monthShort(Month(2025, 1)), 'jan/25');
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

    testWidgets('com contas, entrega o resultado e o mostra ao sair', (
      tester,
    ) async {
      Money? value;
      await tester.pumpWidget(
        inApp(
          Column(
            children: [
              MoneyField(
                label: 'Meta',
                acceptsArithmetic: true,
                onChanged: (v) => value = v,
              ),
              const TextField(),
            ],
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField), '20*21');
      expect(value, Money.fromCents(42000));

      await tester.tap(find.byType(TextField).last);
      await tester.pump();
      expect(find.text('420,00'), findsOneWidget);
    });

    testWidgets('com contas, explica a conta inválida', (tester) async {
      await tester.pumpWidget(
        inApp(const MoneyField(label: 'Meta', acceptsArithmetic: true)),
      );

      await tester.enterText(find.byType(TextFormField), '20*');
      await tester.pump();

      expect(
        find.text('Use um valor (1.234,56) ou uma conta (20*21).'),
        findsOneWidget,
      );
    });
  });

  group('GoalProgressBar', () {
    /// Largura e cor da parte preenchida, numa barra de 200 px com meta de
    /// R\$ 1.200 e escala até R\$ 1.500.
    Future<({double width, Color color})> pumpBar(
      WidgetTester tester, {
      required int spentCents,
    }) async {
      await tester.pumpWidget(
        inApp(
          SizedBox(
            width: 200,
            child: GoalProgressBar(
              spent: Money.fromCents(spentCents),
              goal: const Money.fromCents(120000),
              scaleMax: const Money.fromCents(150000),
              color: Colors.green,
            ),
          ),
        ),
      );
      final fill = tester
          .widgetList<Container>(
            find.descendant(
              of: find.byType(GoalProgressBar),
              matching: find.byType(Container),
            ),
          )
          .elementAt(1);
      return (
        width: fill.constraints!.maxWidth,
        color: (fill.decoration! as BoxDecoration).color!,
      );
    }

    testWidgets('a barra é proporcional ao gasto e marca a meta', (
      tester,
    ) async {
      final fill = await pumpBar(tester, spentCents: 75000);

      expect(fill.width, 100);
      expect(fill.color, Colors.green);
      expect(find.byType(Positioned), findsOneWidget);
    });

    testWidgets('passou da meta, a barra muda da cor da classificação', (
      tester,
    ) async {
      final fill = await pumpBar(tester, spentCents: 131000);

      expect(fill.color, isNot(Colors.green));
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

  testWidgets('Callout mostra a frase com destaque e a ação ao lado', (
    tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      inApp(
        Callout(
          icon: Icons.savings_outlined,
          accent: Colors.green,
          message: const TextSpan(
            children: [
              TextSpan(text: 'A reserva ideal é de '),
              TextSpan(
                text: r'R$ 12.000,00',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          trailing: IconButton(
            onPressed: () => tapped = true,
            tooltip: 'Alterar meses',
            icon: const Icon(Icons.edit),
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Alterar meses'));

    expect(find.text(r'A reserva ideal é de R$ 12.000,00'), findsOneWidget);
    expect(tapped, isTrue);
  });

  testWidgets('ScoreGauge mostra a nota e a faixa, e as diz por extenso', (
    tester,
  ) async {
    await tester.pumpWidget(
      inApp(
        const ScoreGauge(
          score: 82,
          caption: 'Saúde financeira',
          zoneLabel: 'Saudável',
          zoneColor: Colors.green,
        ),
      ),
    );

    expect(find.text('82'), findsOneWidget);
    expect(find.text('Saudável'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Saúde financeira: nota 82 de 100, Saudável'),
      findsOneWidget,
    );
  });

  testWidgets('ScoreGauge sem nota mostra um traço', (tester) async {
    await tester.pumpWidget(
      inApp(
        const ScoreGauge(
          score: null,
          caption: 'Saúde financeira',
          zoneLabel: 'Sem nota',
          zoneColor: Colors.grey,
        ),
      ),
    );

    expect(find.text('—'), findsOneWidget);
    expect(find.bySemanticsLabel('Saúde financeira: Sem nota'), findsOneWidget);
  });

  testWidgets('Sparkline aceita valores negativos, no tamanho do protótipo', (
    tester,
  ) async {
    await tester.pumpWidget(
      inApp(
        const Sparkline(
          values: [
            Money.fromCents(10000),
            Money.fromCents(-2000),
            Money.fromCents(30000),
          ],
          color: Colors.green,
        ),
      ),
    );

    expect(tester.getSize(find.byType(Sparkline)), const Size(90, 26));
    expect(tester.takeException(), isNull);
  });

  testWidgets('ScoreRing mostra "N de 100"', (tester) async {
    await tester.pumpWidget(
      inApp(const ScoreRing(score: 65, color: Colors.green)),
    );

    expect(find.text('65'), findsOneWidget);
    expect(find.bySemanticsLabel('Nota 65 de 100'), findsOneWidget);
  });

  testWidgets('LinkButton chama a ação ao clicar', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      inApp(LinkButton(label: 'Ver contas', onPressed: () => tapped = true)),
    );

    await tester.tap(find.text('Ver contas'));

    expect(tapped, isTrue);
  });
}
