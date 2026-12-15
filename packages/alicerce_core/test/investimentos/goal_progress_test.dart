import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  test('mostra a parte da meta já alcançada', () {
    const progress = GoalProgress(
      current: Money.fromCents(250000),
      target: Money.fromCents(1000000),
    );

    expect(progress.ratio, 0.25);
    expect(progress.isReached, isFalse);
  });

  test('passou da meta: alcançada, com mais de 100%', () {
    const progress = GoalProgress(
      current: Money.fromCents(1200000),
      target: Money.fromCents(1000000),
    );

    expect(progress.isReached, isTrue);
    expect(progress.ratio, 1.2);
  });

  test('sem meta não há percentual nem meta alcançada', () {
    const progress = GoalProgress(
      current: Money.fromCents(100),
      target: Money.zero,
    );

    expect(progress.hasTarget, isFalse);
    expect(progress.ratio, isNull);
    expect(progress.isReached, isFalse);
  });
}
