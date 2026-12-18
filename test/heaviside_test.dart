import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';
import 'package:test/test.dart';

void main() {
  test('heaviside is 0 before the switch and 1 from it on', () {
    expect(heaviside(-0.001), 0);
    expect(heaviside(0), 1);
    expect(heaviside(3), 1);
  });

  group('laplaceOfDelayed', () {
    // f(t) = 4(1 − e^(−t/2)), F(s) = 2/(s(s + 0.5)): a lagged scale-up.
    final lagged = RationalFunction.fromCoefficients([2], [1, 0.5, 0]);

    test('matches the numerical transform of the delayed signal', () {
      final delayed = laplaceOfDelayed(lagged, 5);
      double signal(double t) =>
          heaviside(t - 5) * 4 * (1 - math.exp(-(t - 5) / 2));
      for (final s in [0.3, 1.0, 2.0]) {
        expect(
          delayed(s),
          closeTo(laplaceTransformNumeric(signal, s), 1e-6),
          reason: 's = $s',
        );
        expect(delayed(s), closeTo(math.exp(-5 * s) * lagged(s), 1e-15));
      }
    });

    test('inverse is zero before the delay and shifted after it', () {
      final f = laplaceOfDelayed(lagged, 5).inverse();
      expect(f(0), 0);
      expect(f(4.999), 0);
      expect(f(5), closeTo(0, 1e-12));
      expect(f(7), closeTo(4 * (1 - math.exp(-1)), 1e-9));
    });

    test('shiftedExpression substitutes t − a', () {
      final e = laplaceOfDelayed(lagged, 5).shiftedExpression();
      expect(e.evaluate({'t': 9}), closeTo(4 * (1 - math.exp(-2)), 1e-9));
      final undelayed = laplaceOfDelayed(lagged, 0);
      expect(
        undelayed.shiftedExpression().evaluate({'t': 2}),
        closeTo(4 * (1 - math.exp(-1)), 1e-9),
      );
      expect(undelayed.toString(), lagged.toString());
    });

    test('a delayed step is a step that starts later', () {
      final step = laplaceOfDelayed(Expr.parse('1').laplace(), 2);
      expect(step(1), closeTo(math.exp(-2), 1e-15));
      expect(step.inverse()(1.5), 0);
      expect(step.inverse()(2.5), closeTo(1, 1e-12));
      expect(step.toString(), 'e^(-2s)·(1)/(s)');
    });

    test('rejects negative or non-finite delays', () {
      expect(() => laplaceOfDelayed(lagged, -1), throwsArgumentError);
      expect(
        () => laplaceOfDelayed(lagged, double.infinity),
        throwsArgumentError,
      );
      expect(() => laplaceOfDelayed(lagged, double.nan), throwsArgumentError);
    });
  });
}
