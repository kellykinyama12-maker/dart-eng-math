import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';
import 'package:test/test.dart';

void main() {
  group('symbolic integration', () {
    test('antiderivatives differentiate back to the integrand', () {
      const integrands = [
        'x^3',
        '3x^2 + 2x + 1',
        'sin(2x)',
        'exp(3x + 1)',
        '1/x',
        '1/(2x + 1)',
        'x*exp(x^2)', // substitution
        'x*sin(x)', // by parts
        'x^2*exp(x)', // tabular by parts
        'x*ln(x)',
        'x^2*ln(2x + 1)',
        'ln(x)',
        'tan(x)',
        'sin(x)^2', // power reduction
        'cos(x)*sin(x)',
        'sqrt(x)',
        '1/sqrt(x)',
        '2^x',
        'x/(x^2 + 1)', // log rule
        '(2x + 1)^5',
        'x*3^x',
        'exp(-x)*x',
        'cos(x)^2*sin(x)', // substitution with a power
      ];
      for (final s in integrands) {
        final f = Expr.parse(s);
        final integral = f.antiderivative('x');
        final check = integral.derivative('x');
        for (final x in [0.4, 1.3, 2.2]) {
          expect(
            check.evaluate({'x': x}),
            closeTo(f.evaluate({'x': x}), 1e-9),
            reason: '∫ $s = $integral',
          );
        }
      }
    });

    test('readable results for common forms', () {
      String integrate(String s) =>
          Expr.parse(s).antiderivative('x').toString();
      expect(integrate('x*sin(x)'), 'sin(x) - x*cos(x)');
      expect(integrate('x*exp(x^2)'), '0.5*exp(x^2)');
      expect(integrate('1/x'), 'ln(abs(x))');
      expect(integrate('ln(x)'), 'x*ln(x) - x');
      expect(integrate('exp(-x)*x'), '-x*exp(-x) - exp(-x)');
      expect(integrate('1/sqrt(x)'), '2*x^0.5');
    });

    test('other variables are treated as constants', () {
      final f = Expr.parse('y*x^2 + y^2');
      final integral = f.antiderivative('x');
      expect(
        integral.derivative('x').evaluate({'x': 1.5, 'y': 2}),
        closeTo(f.evaluate({'x': 1.5, 'y': 2}), 1e-12),
      );
    });

    test('definite integrals', () {
      expect(
        Expr.parse('sin(x)').definiteIntegral('x', 0, math.pi),
        closeTo(2, 1e-12),
      );
      expect(
        Expr.parse('x*exp(x)').definiteIntegral('x', 0, 1),
        closeTo(1, 1e-12),
      );
      expect(
        Expr.parse('a*x').definiteIntegral('x', 0, 2, {'a': 3}),
        closeTo(6, 1e-12),
      );
    });

    test('non-elementary integrals are reported, not guessed', () {
      expect(
        () => Expr.parse('exp(x^2)').antiderivative('x'),
        throwsUnsupportedError,
      );
      expect(
        () => Expr.parse('sin(x)/x').antiderivative('x'),
        throwsUnsupportedError,
      );
    });

    test('double integrals over non-rectangular regions', () {
      // Area of the unit disc.
      final area = doubleIntegral(
        (x, y) => 1,
        -1,
        1,
        (x) => -math.sqrt(1 - x * x),
        (x) => math.sqrt(1 - x * x),
        panels: 200,
      );
      expect(area, closeTo(math.pi, 1e-4));
      expect(
        doubleIntegral((x, y) => x * y, 0, 1, (x) => 0, (x) => 2),
        closeTo(1, 1e-12),
      );
    });
  });

  group('power series', () {
    List<double> coefficients(PowerSeries s) => s.coefficients;

    test('arithmetic matches known identities', () {
      final exp = PowerSeries.exp(10);
      final exp2x = PowerSeries([
        for (var n = 0; n < 10; n++) math.pow(2, n) / _factorial(n),
      ]);
      _expectClose(coefficients(exp * exp), coefficients(exp2x));
      final sin = PowerSeries.sin(12), cos = PowerSeries.cos(12);
      _expectClose(coefficients(sin * sin + cos * cos), [
        1,
        ...List.filled(11, 0.0),
      ]);
      _expectClose(
        coefficients(sin.derivative()),
        coefficients(cos).sublist(0, 11),
      );
      _expectClose(
        coefficients(cos.integral()).sublist(0, 12),
        coefficients(sin),
      );
      _expectClose(
        coefficients(
          PowerSeries.constant(1, 8) / PowerSeries([1, -1, 0, 0, 0, 0, 0, 0]),
        ),
        coefficients(PowerSeries.geometric(8)),
      );
    });

    test('composition, exp, log and pow', () {
      // exp(sin x) = 1 + x + x²/2 − x⁴/8 − x⁵/15 + …
      _expectClose(
        coefficients(PowerSeries.exp(6).compose(PowerSeries.sin(6))),
        [1, 1, 0.5, 0, -1 / 8, -1 / 15],
      );
      _expectClose(
        coefficients(PowerSeries.sin(8).expOf()),
        coefficients(PowerSeries.exp(8).compose(PowerSeries.sin(8))),
      );
      _expectClose(
        coefficients(PowerSeries.exp(8).logOf()),
        coefficients(PowerSeries.x(8)),
      );
      _expectClose(
        coefficients(PowerSeries([1, 1, 0, 0, 0, 0]).pow(0.5)),
        coefficients(PowerSeries.binomial(0.5, 6)),
      );
      // sec x = 1/cos x = 1 + x²/2 + 5x⁴/24 + …
      _expectClose(coefficients(PowerSeries.cos(6).reciprocal()), [
        1,
        0,
        0.5,
        0,
        5 / 24,
        0,
      ]);
      expect(
        () => PowerSeries.exp(4).compose(PowerSeries.cos(4)),
        throwsArgumentError,
      );
    });

    test('Maclaurin and Taylor series from expressions', () {
      _expectClose(
        coefficients(maclaurinSeries(Expr.parse('exp(x)'), 'x', 8)),
        coefficients(PowerSeries.exp(8)),
      );
      _expectClose(coefficients(taylorSeries(Expr.parse('ln(x)'), 'x', 1, 5)), [
        0,
        1,
        -0.5,
        1 / 3,
        -0.25,
      ]);
      final atan = PowerSeries.atan(400);
      expect(atan(0.5), closeTo(math.atan(0.5), 1e-12));
      expect(PowerSeries.ln1p(30).radiusOfConvergence, closeTo(1, 0.05));
      expect(PowerSeries.geometric(10).radiusOfConvergence, 1);
      expect(PowerSeries([1, 2, 3]).toPolynomial(), Polynomial([3, 2, 1]));
      expect(
        PowerSeries.exp(4).format(),
        '1 + x + 0.5x^2 + 0.166667x^3 + O(x^4)',
      );
    });

    test('generating functions count things', () {
      // Fibonacci: x/(1 − x − x²)
      expect(
        PowerSeries.rational([0, 1], [1, -1, -1], 11).coefficients.last,
        55,
      );
      // Ways to make 10 from coins {1, 2, 5}: coefficient of x¹⁰ in
      // 1/((1−x)(1−x²)(1−x⁵)).
      PowerSeries coin(int d) =>
          PowerSeries.rational([1], [1, ...List.filled(d - 1, 0), -1], 11);
      expect((coin(1) * coin(2) * coin(5)).coefficients[10], 10);
      // Integer partitions of 10: Π 1/(1 − xᵏ)
      var partitions = PowerSeries.constant(1, 11);
      for (var k = 1; k <= 10; k++) {
        partitions = partitions * coin(k);
      }
      expect(partitions.coefficients[10], 42);
    });

    test('series summation with acceleration', () {
      final ln2 = sumSeries((n) => (n.isEven ? 1 : -1) / (n + 1));
      expect(ln2.converged, isTrue);
      expect(ln2.sum, closeTo(math.ln2, 1e-12));
      expect(ln2.terms, lessThan(40)); // the raw series needs ~10¹² terms
      final geometric = sumSeries((n) => math.pow(0.5, n).toDouble());
      expect(geometric.sum, closeTo(2, 1e-12));
      expect(sumSeries((n) => 1 / (n + 1), maxTerms: 2000).converged, isFalse);
    });

    test('Fourier series of a square wave', () {
      final square = fourierSeries((t) => t < 0.5 ? 1 : -1, 1, 7);
      expect(square.a0, closeTo(0, 1e-12));
      expect(square.b[0], closeTo(4 / math.pi, 1e-9));
      expect(square.b[1], closeTo(0, 1e-9)); // only odd harmonics
      expect(square.b[2], closeTo(4 / (3 * math.pi), 1e-9));
      expect(square.amplitudes[0], closeTo(4 / math.pi, 1e-9));
      expect(square(0.25), closeTo(1, 0.1));
    });
  });

  group('Laplace transforms', () {
    void expectTransformMatchesNumeric(String source) {
      final f = Expr.parse(source);
      final transform = f.laplace();
      final ft = f.toFunction('t');
      for (final s in [3.0, 5.5]) {
        expect(
          transform(s),
          closeTo(laplaceTransformNumeric(ft, s), 1e-7),
          reason: 'L{$source} = $transform at s = $s',
        );
      }
    }

    test('table entries agree with the integral definition', () {
      for (final s in [
        '1',
        't',
        't^3',
        'exp(-2t)',
        'sin(3t)',
        'cos(t)',
        't*exp(-t)',
        'exp(-t)*sin(2t)',
        '3 + 2t - exp(t)',
        't*exp(-t)*cos(2t)',
        'sin(2t + 1)',
        '2^(-t)',
      ]) {
        expectTransformMatchesNumeric(s);
      }
      expect(Expr.parse('sin(3t)').laplace().toString(), '(3)/(s^2 + 9)');
      expect(
        Expr.parse('t*exp(-t)').laplace().toString(),
        '(1)/(s^2 + 2s + 1)',
      );
    });

    test('inverse transform by partial fractions', () {
      String inverse(List<num> n, List<num> d) =>
          RationalFunction.fromCoefficients(n, d).inverseLaplace().toString();
      expect(inverse([1], [1, 3, 2]), 'exp(-t) - exp(-2*t)');
      expect(inverse([1], [1, 2, 1]), 't*exp(-t)'); // repeated pole
      expect(inverse([1], [1, 0, 1]), 'sin(t)'); // complex poles
      expect(inverse([1, 0], [1, 0, 4]), 'cos(2*t)');
      expect(inverse([1], [1, 0, 0, 0]), '0.5*t^2'); // triple pole at 0
      expect(
        () =>
            RationalFunction.fromCoefficients([1, 0], [1, 1]).inverseLaplace(),
        throwsArgumentError,
      );
    });

    test('round trip: L⁻¹{L{f}} = f', () {
      for (final s in [
        't*exp(-t)*sin(2t)',
        '3 + 2t - exp(t)',
        't^2*exp(-3t)',
        'cos(4t) - t',
      ]) {
        final f = Expr.parse(s);
        final back = f.laplace().inverseLaplace();
        for (final t in [0.3, 1.1, 2.6]) {
          expect(
            back.evaluate({'t': t}),
            closeTo(f.evaluate({'t': t}), 1e-8),
            reason: '$s came back as $back',
          );
        }
      }
    });

    test('solving ODEs with initial conditions', () {
      // y'' + 3y' + 2y = 0, y(0) = 1, y'(0) = 0
      expect(
        solveLinearOde([1, 3, 2], [1, 0]).toString(),
        '2*exp(-t) - exp(-2*t)',
      );
      // y'' + y = 1 (unit step), y(0) = y'(0) = 0
      expect(
        solveLinearOde(
          [1, 0, 1],
          [0, 0],
          forcing: Expr.parse('1').laplace(),
        ).toString(),
        '1 - cos(t)',
      );
      // Damped oscillator: y'' + 2y' + 5y = 0, y(0) = 1, y'(0) = 0
      final y = solveLinearOde([1, 2, 5], [1, 0]);
      for (final t in [0.0, 0.7, 2.0]) {
        final expected =
            math.exp(-t) * (math.cos(2 * t) + 0.5 * math.sin(2 * t));
        expect(y.evaluate({'t': t}), closeTo(expected, 1e-12));
      }
      expect(() => solveLinearOde([1, 3, 2], [1]), throwsArgumentError);
    });

    test('stability, initial and final value theorems', () {
      final stepResponse =
          RationalFunction.fromCoefficients([2], [1, 2]) *
          Expr.parse('1').laplace(); // 2/(s+2) driven by a unit step
      expect(stepResponse.finalValue(), closeTo(1, 1e-12));
      expect(stepResponse.initialValue(), 0);
      expect(
        RationalFunction.fromCoefficients([1], [1, 2, 5]).isStable,
        isTrue,
      );
      expect(RationalFunction.fromCoefficients([1], [1, -1]).isStable, isFalse);
      expect(
        () => RationalFunction.fromCoefficients([1], [1, 0, 1]).finalValue(),
        throwsStateError,
      );
    });

    test('numerical inverse (Gaver–Stehfest)', () {
      expect(
        inverseLaplaceNumeric((s) => 1 / (s + 1), 1),
        closeTo(math.exp(-1), 1e-4),
      );
      expect(inverseLaplaceNumeric((s) => 1 / (s * s), 2), closeTo(2, 1e-4));
    });

    test('unsupported inputs are reported', () {
      expect(() => Expr.parse('sin(t)^2').laplace(), throwsUnsupportedError);
      expect(() => Expr.parse('exp(t^2)').laplace(), throwsUnsupportedError);
      expect(() => Expr.parse('a*t').laplace(), throwsArgumentError);
    });
  });
}

double _factorial(int n) => n <= 1 ? 1 : n * _factorial(n - 1);

void _expectClose(List<double> actual, List<num> expected) {
  expect(actual.length, expected.length);
  for (var i = 0; i < expected.length; i++) {
    expect(actual[i], closeTo(expected[i], 1e-12), reason: 'coefficient $i');
  }
}
