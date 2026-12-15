import '../shared/money.dart';

/// Calcula um valor digitado como conta, no formato brasileiro (ADR 0012):
/// `20*21` (marmita × dias úteis), `270*4`, `(50+30)*4`, `1.200/12`,
/// `12,50*2`. Aceita `+ - * /`, parênteses, espaços e o prefixo `R$`.
/// Um número sozinho (`1.234,56`) também vale.
///
/// O resultado é arredondado ao centavo (meio centavo para longe do zero).
/// Devolve `null` se a conta for inválida ou dividir por zero.
///
/// ```dart
/// evaluateAmountExpression('20*21'); // R$ 420,00
/// evaluateAmountExpression('100/3'); // R$ 33,33
/// ```
Money? evaluateAmountExpression(String text) {
  final normalized = text.replaceAll('R\$', '').replaceAll(' ', '');
  if (normalized.isEmpty || normalized.length > maxExpressionLength) {
    return null;
  }
  final tokens = _tokenize(normalized);
  if (tokens == null) return null;
  final parser = _Parser(tokens);
  final result = parser.parseExpression();
  if (result == null || !parser.isAtEnd) return null;
  return result.roundedToCents();
}

/// Limite de tamanho da conta: o bastante para qualquer conta de orçamento e
/// curto o suficiente para os números não estourarem.
const maxExpressionLength = 60;

/// Número em reais no formato brasileiro: milhar com ponto (em grupos de
/// três) e decimais depois da vírgula.
final _brazilianNumber = RegExp(r'^(\d{1,3}(?:\.\d{3})+|\d+)(?:,(\d{1,4}))?$');

final _numberCharacters = RegExp(r'[\d.,]');

List<Object>? _tokenize(String text) {
  final tokens = <Object>[];
  var index = 0;
  while (index < text.length) {
    final character = text[index];
    if ('+-*/()'.contains(character)) {
      tokens.add(character);
      index++;
      continue;
    }
    if (!_numberCharacters.hasMatch(character)) return null;
    final start = index;
    while (index < text.length && _numberCharacters.hasMatch(text[index])) {
      index++;
    }
    final number = _parseNumber(text.substring(start, index));
    if (number == null) return null;
    tokens.add(number);
  }
  return tokens;
}

_Fraction? _parseNumber(String text) {
  final match = _brazilianNumber.firstMatch(text);
  if (match == null) return null;
  final integerPart = int.parse(match.group(1)!.replaceAll('.', ''));
  final decimals = match.group(2) ?? '';
  var denominator = 1;
  for (var digit = 0; digit < decimals.length; digit++) {
    denominator *= 10;
  }
  final decimalPart = decimals.isEmpty ? 0 : int.parse(decimals);
  return _Fraction(integerPart * denominator + decimalPart, denominator);
}

/// Descida recursiva com a precedência de sempre: parênteses, sinal,
/// multiplicação e divisão, soma e subtração.
class _Parser {
  _Parser(this._tokens);

  final List<Object> _tokens;
  var _position = 0;

  bool get isAtEnd => _position == _tokens.length;

  Object? get _current => isAtEnd ? null : _tokens[_position];

  _Fraction? parseExpression() {
    var result = _parseTerm();
    while (result != null && (_current == '+' || _current == '-')) {
      final operator = _tokens[_position++];
      final right = _parseTerm();
      if (right == null) return null;
      result = operator == '+' ? result + right : result - right;
    }
    return result;
  }

  _Fraction? _parseTerm() {
    var result = _parseFactor();
    while (result != null && (_current == '*' || _current == '/')) {
      final operator = _tokens[_position++];
      final right = _parseFactor();
      if (right == null) return null;
      result = operator == '*' ? result * right : result.dividedBy(right);
    }
    return result;
  }

  _Fraction? _parseFactor() {
    final token = _current;
    if (token == '-') {
      _position++;
      return _parseFactor()?.negated();
    }
    if (token == '(') {
      _position++;
      final inner = parseExpression();
      if (inner == null || _current != ')') return null;
      _position++;
      return inner;
    }
    if (token is _Fraction) {
      _position++;
      return token;
    }
    return null;
  }
}

/// Fração exata, para `100/3*3` dar 100 e não 99,99.
final class _Fraction {
  /// Guarda a fração simplificada e com o denominador positivo.
  factory _Fraction(int numerator, int denominator) {
    final sign = denominator.isNegative ? -1 : 1;
    // gcd(0, d) = |d|: nunca zero, porque o denominador nunca é zero.
    final divisor = numerator.gcd(denominator);
    return _Fraction._(
      sign * numerator ~/ divisor,
      sign * denominator ~/ divisor,
    );
  }

  const _Fraction._(this.numerator, this.denominator);

  final int numerator;

  /// Sempre positivo.
  final int denominator;

  _Fraction operator +(_Fraction other) => _Fraction(
    numerator * other.denominator + other.numerator * denominator,
    denominator * other.denominator,
  );

  _Fraction operator -(_Fraction other) => this + other.negated();

  _Fraction operator *(_Fraction other) =>
      _Fraction(numerator * other.numerator, denominator * other.denominator);

  /// `null` na divisão por zero.
  _Fraction? dividedBy(_Fraction other) => other.numerator == 0
      ? null
      : _Fraction(numerator * other.denominator, denominator * other.numerator);

  _Fraction negated() => _Fraction(-numerator, denominator);

  Money roundedToCents() {
    final scaled = numerator.abs() * 100;
    final cents = (scaled * 2 + denominator) ~/ (denominator * 2);
    return Money.fromCents(numerator.isNegative ? -cents : cents);
  }
}
