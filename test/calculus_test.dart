import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';
import 'package:test/test.dart';

void main() {
  group('symbolic differentiation', () {
    String d(String source, [int order = 1]) =>
        Expr.parse(source).derivative('x', order).toString();

    test('standard rules produce simplified results', () {
      expect(d('x^3'), '3*x^2');
      expect(d('x^2*sin(x)'), '2*x*sin(x) + x^2*cos(x)'); // product rule
      expect(d('exp(2x)'), '2*exp(2*x)'); // chain rule
      expect(d('ln(x)'), '1/x');
      expect(d('sqrt(x^2 + 1)'), 'x/sqrt(x^2 + 1)');
      expect(d('2^x'), '2^x*ln(2)');
      expect(d('x^x'), 'x^x*(ln(x) + 1)');
      expect(d('x^3', 2), '6*x');
      expect(d('5'), '0');
    });

    test('derivatives agree with finite differences at many points', () {
      const sources = [
        '1/(1 + exp(-x))',
        'tan(x)*cos(x)^2',
        'tanh(3x) - x/(x^2 + 1)',
        'sqrt(x)*ln(x + 2)',
        'abs(x - 2)^3',
      ];
      for (final s in sources) {
        final f = Expr.parse(s).toFunction('x');
        final df = Expr.parse(s).derivative('x').toFunction('x');
        for (final x in [0.3, 0.7, 1.1, 2.5]) {
          expect(
            df(x),
            closeTo(centralDifference(f, x), 1e-6),
            reason: '$s at $x',
          );
        }
      }
    });

    test('gradient of a multivariable expression', () {
      final g = Expr.parse('x^2*y + y^3').gradient();
      expect(g.map((k, v) => MapEntry(k, '$v')), {
        'x': '2*x*y',
        'y': 'x^2 + 3*y^2',
      });
    });

    test('simplifier identities', () {
      String s(String source) => Expr.parse(source).simplify().toString();
      expect(s('x*x*x'), 'x^3');
      expect(s('x + x'), '2*x');
      expect(s('0*y + 1*x - 0'), 'x');
      expect(s('(x^2)^3'), 'x^6');
      expect(s('x^3/x'), 'x^2');
      expect(s('-(-x)'), 'x');
      expect(s('ln(exp(y))'), 'y');
      expect(s('sin(0) + cos(0)'), '1');
      expect(s('sin(1)'), 'sin(1)'); // stays exact, not 0.8414…
    });

    test('Taylor polynomials approximate the function', () {
      final expTaylor = Expr.parse('exp(x)').taylor('x', 0, 8);
      expect(expTaylor.evaluate({'x': 0.5}), closeTo(math.exp(0.5), 1e-8));
      final sinTaylor = Expr.parse('sin(x)').taylor('x', 0, 7);
      expect(sinTaylor.variables, {'x'});
      expect(sinTaylor.evaluate({'x': 0.3}), closeTo(math.sin(0.3), 1e-10));
      final lnTaylor = Expr.parse('ln(x)').taylor('x', 1, 2);
      expect(lnTaylor.evaluate({'x': 1.1}), closeTo(0.095, 1e-12));
    });

    test('parser: precedence, implicit multiplication, constants, errors', () {
      double eval(String s, [Map<String, num> v = const {}]) =>
          Expr.parse(s).evaluate(v);
      expect(eval('2 + 3*4^2'), 50);
      expect(eval('-2^2'), -4);
      expect(eval('2^3^2'), 512); // right-associative
      expect(eval('2x + 3(x - 1)', {'x': 2}), 7);
      expect(eval('2**10'), 1024);
      expect(eval('e^(ln(5))'), closeTo(5, 1e-12));
      expect(eval('cos(pi)'), -1);
      expect(() => Expr.parse('x +'), throwsFormatException);
      expect(() => Expr.parse('foo(x)'), throwsFormatException);
      expect(() => Expr.parse('sin x'), throwsFormatException);
      expect(() => Expr.parse('(x'), throwsFormatException);
      expect(() => Expr.parse('x').evaluate(), throwsArgumentError);
    });

    test('printing round-trips through the parser', () {
      const sources = [
        'x - (y - z)',
        '(x^y)^z',
        'x^-1',
        '-(x*y)',
        'x/(y*z)',
        '(-x)^2',
        'x*-3',
        '2^x^y',
      ];
      const values = {'x': 1.3, 'y': 0.7, 'z': 2.1};
      for (final s in sources) {
        final e = Expr.parse(s);
        expect(
          Expr.parse(e.toString()).evaluate(values),
          closeTo(e.evaluate(values), 1e-12),
          reason: '$s printed as $e',
        );
      }
    });

    test('compile and building expressions in code', () {
      final x = Expr.variable('x'), y = Expr.variable('y');
      final e = (x * x + y * 3).pow(2) - Expr.function('sin', x);
      final f = e.compile(['x', 'y']);
      expect(f([1, 2]), closeTo(49 - math.sin(1), 1e-12));
      expect(() => e.compile(['x']), throwsArgumentError);
    });
  });

  group('automatic differentiation', () {
    test('forward mode gives exact derivatives', () {
      expect(
        derivativeAt((x) => x * x * x + x.sin(), 2),
        closeTo(12 + math.cos(2), 1e-14),
      );
      expect(derivativeAt((x) => x.sigmoid(), 0), closeTo(0.25, 1e-15));
      expect(
        derivativeAt((x) => x.pow(x), 2),
        closeTo(4 * (math.ln2 + 1), 1e-12),
      );
      expect(derivativeAt((x) => Dual(1) / x, 4), closeTo(-1 / 16, 1e-15));
    });

    test('forward mode matches symbolic differentiation', () {
      final symbolic = Expr.parse('exp(-x)*tanh(x) + sqrt(x)/x')
          .derivative('x')
          .toFunction('x');
      for (final x in [0.5, 1.0, 3.0]) {
        final ad = derivativeAt((v) => (-v).exp() * v.tanh() + v.sqrt() / v, x);
        expect(ad, closeTo(symbolic(x), 1e-12));
      }
    });

    test('reverse mode gradient, fan-out and unused inputs', () {
      final r = gradientAt((v) => v[0] * v[1] + v[0].sin(), [2, 3, 7]);
      expect(r.value, closeTo(6 + math.sin(2), 1e-15));
      expect(r.gradient[0], closeTo(3 + math.cos(2), 1e-15));
      expect(r.gradient[1], closeTo(2, 1e-15));
      expect(r.gradient[2], 0);
      // x used twice: gradients must accumulate.
      expect(gradientAt((v) => v[0] * v[0], [5]).gradient, [10]);
    });

    test('backward handles very deep graphs without stack overflow', () {
      final r = gradientAt((v) {
        var y = v[0];
        for (var i = 0; i < 200000; i++) {
          y = y * 1.00001;
        }
        return y;
      }, [1]);
      expect(r.gradient.single, closeTo(math.pow(1.00001, 200000), 1e-6));
    });

    test('Jacobian (forward) and Hessian (reverse + differences)', () {
      // Polar to Cartesian.
      final j = jacobianAt((p) => [p[0] * p[1].cos(), p[0] * p[1].sin()], [
        2,
        math.pi / 6,
      ]);
      expect(j[0][0], closeTo(math.cos(math.pi / 6), 1e-15));
      expect(j[0][1], closeTo(-2 * math.sin(math.pi / 6), 1e-15));
      expect(j[1][0], closeTo(math.sin(math.pi / 6), 1e-15));
      expect(j[1][1], closeTo(2 * math.cos(math.pi / 6), 1e-15));

      final h = hessianAt((v) => v[0] * v[0] * v[1] + v[1].pow(3), [1, 2]);
      expect(h[0][0], closeTo(4, 1e-6));
      expect(h[0][1], closeTo(2, 1e-6));
      expect(h[1][0], closeTo(2, 1e-6));
      expect(h[1][1], closeTo(12, 1e-6));
    });

    test('GradNode.sum and training-style usage', () {
      // Mean squared error of y = w·x on two points, gradient w.r.t. w.
      const xs = [1.0, 2.0], ys = [2.0, 4.0];
      final r = gradientAt((p) {
        final errors = [
          for (var i = 0; i < 2; i++) (p[0] * xs[i] - ys[i]).pow(2),
        ];
        return GradNode.sum(errors) / 2;
      }, [1.5]);
      // d/dw ½Σ(wx − y)² = Σ(wx − y)x = (−0.5)(1) + (−1)(2) = −2.5
      expect(r.gradient.single, closeTo(-2.5, 1e-15));
    });
  });

  group('polynomial calculus', () {
    final p = Polynomial([1, -6, 9, 1]); // x³ − 6x² + 9x + 1

    test('derivative, integral and the fundamental theorem', () {
      expect(p.derivative(), Polynomial([3, -12, 9]));
      expect(p.integral(5).derivative(), p);
      expect(Polynomial([3, 0, 0]).definiteIntegral(0, 2), 8); // ∫3x² = x³
      expect(p.definiteIntegral(0, 3), closeTo(9.75, 1e-12));
      expect(p.toString(), 'x^3 - 6x^2 + 9x + 1');
      expect(Expr.parse(p.toString()).evaluate({'x': 2}), p(2));
    });

    test('stationary and inflection points', () {
      final points = p.stationaryPoints();
      expect(points.map((s) => s.kind), [
        StationaryKind.maximum,
        StationaryKind.minimum,
      ]);
      expect(points[0].x, closeTo(1, 1e-12));
      expect(points[0].value, closeTo(5, 1e-12));
      expect(points[1].x, closeTo(3, 1e-12));
      expect(p.inflectionPoints().single, closeTo(2, 1e-12));
      // x³ has a stationary inflection; x⁴ a flat minimum.
      expect(
        Polynomial([1, 0, 0, 0]).stationaryPoints().single.kind,
        StationaryKind.inflection,
      );
      expect(
        Polynomial([1, 0, 0, 0, 0]).stationaryPoints().single.kind,
        StationaryKind.minimum,
      );
      expect(Polynomial([1, 0, 0, 0, 0]).inflectionPoints(), isEmpty);
    });

    test('arithmetic and roots', () {
      final a = Polynomial([1, -1]), b = Polynomial([1, 1]);
      expect(a * b, Polynomial([1, 0, -1]));
      expect(a + b, Polynomial([2, 0]));
      expect(a - a, Polynomial([0]));
      expect((a * b).realRoots(), [-1, 1]);
      expect(Polynomial([1, -4, 4]).realRoots(), [2]); // double root once
      expect(Polynomial([7]).roots(), isEmpty);
    });
  });

  group('limits', () {
    test('indeterminate forms', () {
      expect(limit((x) => math.sin(x) / x, 0), closeTo(1, 1e-10));
      expect(limit((x) => (x * x - 1) / (x - 1), 1), closeTo(2, 1e-10));
      expect(
        limit((x) => math.pow(1 + x, 1 / x).toDouble(), 0),
        closeTo(math.e, 1e-9),
      );
      expect(limit((x) => (1 - math.cos(x)) / (x * x), 0), closeTo(0.5, 1e-8));
      expect(
        limit((x) => x * math.log(x), 0, side: LimitSide.right),
        closeTo(0, 1e-9),
      );
      expect(limit(math.sqrt, 0, side: LimitSide.right), closeTo(0, 1e-5));
    });

    test('infinite limits and limits at infinity', () {
      expect(limit((x) => 1 / (x * x), 0), double.infinity);
      expect(
        limit((x) => 1 / x, 0, side: LimitSide.left),
        double.negativeInfinity,
      );
      expect(() => limit((x) => 1 / x, 0), throwsStateError);
      expect(() => limit((x) => x.abs() / x, 0), throwsStateError); // jump
      expect(
        limitAtInfinity((x) => (3 * x * x + 1) / (x * x + 5)),
        closeTo(3, 1e-9),
      );
      expect(
        limitAtInfinity((x) => math.pow(1 + 1 / x, x).toDouble()),
        closeTo(math.e, 1e-8),
      );
      expect(limitAtInfinity((x) => x), double.infinity);
    });
  });

  group('integration', () {
    test('Riemann sums converge at the expected rates', () {
      double f(double x) => x * x;
      const exact = 1 / 3;
      final left = (riemannSum(f, 0, 1, 1000, rule: RiemannRule.left) - exact)
          .abs();
      final mid = (riemannSum(f, 0, 1, 1000) - exact).abs();
      expect(left, closeTo(5e-4, 1e-5)); // O(1/n)
      expect(mid, lessThan(1e-7)); // O(1/n²)
    });

    test('adaptive Simpson and Gauss–Legendre', () {
      expect(adaptiveSimpson(math.sin, 0, math.pi), closeTo(2, 1e-10));
      expect(adaptiveSimpson((x) => math.sqrt(x), 0, 1), closeTo(2 / 3, 1e-8));
      // 5-point Gauss is exact for degree ≤ 9 with a single panel.
      expect(
        gaussLegendre((x) => math.pow(x, 9).toDouble() + x, 0, 2),
        closeTo(102.4 + 2, 1e-10),
      );
      expect(
        gaussLegendre(math.exp, 0, 1, panels: 10),
        closeTo(math.e - 1, 1e-14),
      );
    });

    test('improper integrals', () {
      expect(
        improperIntegral((x) => math.exp(-x), 0, double.infinity),
        closeTo(1, 1e-9),
      );
      expect(
        improperIntegral((x) => 1 / (x * x), 1, double.infinity),
        closeTo(1, 1e-12),
      );
      expect(
        improperIntegral(
          (x) => math.exp(-x * x),
          double.negativeInfinity,
          double.infinity,
        ),
        closeTo(math.sqrt(math.pi), 1e-9),
      );
      expect(improperIntegral((x) => x, 2, 0), closeTo(-2, 1e-12));
      // Slow tails: the old ∞ → [0, 1) mapping was ~2% off on this one.
      expect(
        improperIntegral(
          (t) => t * math.exp(-t / 200) / 200,
          0,
          double.infinity,
        ),
        closeTo(200, 1e-8),
      );
      expect(
        improperIntegral(
          (x) => 1 / (1 + x * x),
          double.negativeInfinity,
          double.infinity,
        ),
        closeTo(math.pi, 1e-10),
      );
    });

    test('arc length', () {
      expect(arcLength((x) => x, 0, 1), closeTo(math.sqrt2, 1e-9));
      double cosh(double x) => (math.exp(x) + math.exp(-x)) / 2;
      double sinh(double x) => (math.exp(x) - math.exp(-x)) / 2;
      expect(arcLength(cosh, 0, 1), closeTo(sinh(1), 1e-8));
    });
  });

  group('optimisation', () {
    test('findExtrema locates and classifies', () {
      final extrema = findExtrema(math.sin, 0, 4 * math.pi);
      expect(extrema.map((e) => e.kind), [
        StationaryKind.maximum,
        StationaryKind.minimum,
        StationaryKind.maximum,
        StationaryKind.minimum,
      ]);
      expect(extrema.first.x, closeTo(math.pi / 2, 1e-6));
      expect(extrema.last.value, closeTo(-1, 1e-10));
    });

    test('golden-section search', () {
      final r = goldenSectionSearch((x) => (x - 2) * (x - 2) + 1, 0, 5);
      expect(r.x, closeTo(2, 1e-6));
      expect(r.value, closeTo(1, 1e-12));
    });
  });
}
