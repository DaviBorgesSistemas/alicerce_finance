/// Valor em reais guardado em **centavos inteiros**, para nunca haver erro de
/// arredondamento (ADR 0003).
///
/// Em lançamentos, negativo é saída e positivo é entrada.
///
/// ```dart
/// final mercado = Money.fromCents(-45990); // -R$ 459,90
/// final total = mercado + Money.fromCents(-1200);
/// ```
final class Money implements Comparable<Money> {
  const Money.fromCents(this.cents);

  static const zero = Money.fromCents(0);

  /// Converte o texto digitado em formato brasileiro: `1.234,56`, `-12,5`,
  /// `R$ 3`, `0,07`. Devolve `null` se o texto não for um valor válido ou
  /// tiver mais de duas casas decimais.
  static Money? tryParse(String text) {
    final normalized = text.replaceAll('R\$', '').replaceAll(' ', '').trim();
    final match = _brazilianAmount.firstMatch(normalized);
    if (match == null) return null;

    final isNegative = match.group(1) == '-';
    final reais = int.parse(match.group(2)!.replaceAll('.', ''));
    final decimals = (match.group(3) ?? '').padRight(2, '0');
    final cents = reais * 100 + int.parse(decimals);
    return Money.fromCents(isNegative ? -cents : cents);
  }

  /// Sinal opcional, reais com ou sem pontos de milhar, até duas casas
  /// decimais depois da vírgula.
  static final _brazilianAmount = RegExp(
    r'^(-?)(\d{1,3}(?:\.\d{3})+|\d+)(?:,(\d{1,2}))?$',
  );

  /// Soma uma lista de valores; lista vazia dá zero.
  static Money sum(Iterable<Money> values) =>
      values.fold(zero, (total, value) => total + value);

  final int cents;

  bool get isZero => cents == 0;
  bool get isNegative => cents < 0;
  bool get isPositive => cents > 0;

  Money abs() => Money.fromCents(cents.abs());

  Money operator +(Money other) => Money.fromCents(cents + other.cents);
  Money operator -(Money other) => Money.fromCents(cents - other.cents);
  Money operator -() => Money.fromCents(-cents);
  Money operator *(int times) => Money.fromCents(cents * times);

  bool operator <(Money other) => cents < other.cents;
  bool operator <=(Money other) => cents <= other.cents;
  bool operator >(Money other) => cents > other.cents;
  bool operator >=(Money other) => cents >= other.cents;

  /// Divide em [parts] parcelas que somam exatamente o valor original.
  /// Os centavos que sobram da divisão vão para as primeiras parcelas:
  /// R$ 100,00 em 3 = 33,34 + 33,33 + 33,33.
  List<Money> splitInto(int parts) {
    if (parts < 1) {
      throw ArgumentError.value(parts, 'parts', 'precisa ser 1 ou mais');
    }
    final sign = cents.isNegative ? -1 : 1;
    final base = cents.abs() ~/ parts;
    final remainder = cents.abs() % parts;
    return [
      for (var index = 0; index < parts; index++)
        Money.fromCents(sign * (base + (index < remainder ? 1 : 0))),
    ];
  }

  /// Divide por [divisor] arredondando para o centavo mais próximo (meio
  /// centavo arredonda para longe do zero). Para médias: R$ 100,00 em 3
  /// meses dá R$ 33,33. Para dividir sem perder centavos, use [splitInto].
  Money dividedBy(int divisor) {
    if (divisor < 1) {
      throw ArgumentError.value(divisor, 'divisor', 'precisa ser 1 ou mais');
    }
    final rounded = (cents.abs() * 2 + divisor) ~/ (2 * divisor);
    return Money.fromCents(cents.isNegative ? -rounded : rounded);
  }

  /// Aplica um percentual em pontos-base (400 = 4,00%), arredondando para o
  /// centavo mais próximo (meio centavo arredonda para longe do zero).
  Money percentage(int basisPoints) {
    final scaled = cents * basisPoints;
    final rounded = (scaled.abs() + 5000) ~/ 10000;
    return Money.fromCents(scaled.isNegative ? -rounded : rounded);
  }

  @override
  int compareTo(Money other) => cents.compareTo(other.cents);

  @override
  bool operator ==(Object other) => other is Money && other.cents == cents;

  @override
  int get hashCode => cents.hashCode;

  /// Só para depuração e testes. Na tela, use o formatador do app.
  @override
  String toString() {
    final sign = isNegative ? '-' : '';
    final absolute = cents.abs();
    final decimals = (absolute % 100).toString().padLeft(2, '0');
    return '${sign}R\$ ${absolute ~/ 100},$decimals';
  }
}
