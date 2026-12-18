import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';
import 'package:test/test.dart';

void main() {
  double sinh(double x) => (math.exp(x) - math.exp(-x)) / 2;
  double cosh(double x) => (math.exp(x) + math.exp(-x)) / 2;

  group('hyperbolic functions in Expr', () {
    test('parse, print and re-parse round-trip', () {
      for (final source in [
        'sinh(2*x + 1)',
        'cosh(x)^2 - sinh(x)^2',
        'asinh(x)',
        'acosh(x + 2)',
        'atanh(x/2)',
      ]) {
        final e = Expr.parse(source);
        final again = Expr.parse(e.toString());
        expect(again, e, reason: source);
      }
    });

    test('ar- and arc- spellings are aliases for the inverses', () {
      expect(Expr.parse('arsinh(x)'), Expr.parse('asinh(x)'));
      expect(Expr.parse('arccosh(x)'), Expr.parse('acosh(x)'));
      expect(
        Expr.function('artanh', Expr.variable('x')).toString(),
        'atanh(x)',
      );
      expect(() => Expr.parse('sinh x'), throwsFormatException);
    });

    test('evaluate matches the exponential definitions', () {
      for (final x in [-3.0, -0.4, 0.0, 0.7, 2.5]) {
        expect(
          Expr.parse('sinh(x)').evaluate({'x': x}),
          closeTo(sinh(x), 1e-12),
        );
        expect(
          Expr.parse('cosh(x)').evaluate({'x': x}),
          closeTo(cosh(x), 1e-12),
        );
        expect(
          Expr.parse('cosh(x)^2 - sinh(x)^2').evaluate({'x': x}),
          closeTo(1, 1e-9),
        );
        // Each inverse undoes its function.
        expect(
          Expr.parse('asinh(sinh(x))').toFunction('x')(x),
          closeTo(x, 1e-9),
        );
        expect(
          Expr.parse('atanh(tanh(x))').toFunction('x')(x),
          closeTo(x, 1e-9),
        );
      }
      expect(
        Expr.parse('acosh(cosh(x))').evaluate({'x': 1.5}),
        closeTo(1.5, 1e-12),
      );
      expect(Expr.parse('acosh(x)').evaluate({'x': 0.5}), isNaN);
      // Large negative inputs keep full precision.
      expect(
        Expr.parse('asinh(x)').evaluate({'x': -1e8}),
        closeTo(-19.11382792, 1e-8),
      );
    });

    test('simplify folds exact values and uses symmetry', () {
      expect(Expr.parse('sinh(0) + cosh(0)').simplify().toString(), '1');
      expect(
        Expr.parse('asinh(0) + acosh(1) + atanh(0)').simplify().toString(),
        '0',
      );
      expect(Expr.parse('cosh(-x)').simplify().toString(), 'cosh(x)');
      expect(Expr.parse('sinh(-x)').simplify().toString(), '-sinh(x)');
      expect(Expr.parse('sinh(asinh(x))').simplify().toString(), 'x');
      expect(Expr.parse('sinh(1)').simplify().toString(), 'sinh(1)');
    });

    test('derivatives: no minus sign, unlike sin and cos', () {
      String d(String s) => Expr.parse(s).derivative('x').toString();
      expect(d('sinh(x)'), 'cosh(x)');
      expect(d('cosh(x)'), 'sinh(x)');
      expect(d('sinh(3*x)'), '3*cosh(3*x)');
      expect(d('asinh(x)'), '1/sqrt(x^2 + 1)');
      expect(d('acosh(x)'), '1/sqrt(x^2 - 1)');
      expect(d('atanh(x)'), '1/(1 - x^2)');
      expect(Expr.parse('cosh(x)').derivative('x', 2).toString(), 'cosh(x)');
    });

    test('derivatives agree with central differences', () {
      for (final source in [
        'x*sinh(x^2)',
        'cosh(2x)/x',
        'asinh(3x)',
        'acosh(x + 1.5)',
        'atanh(x/3)',
      ]) {
        final f = Expr.parse(source).toFunction('x');
        final df = Expr.parse(source).derivative('x').toFunction('x');
        for (final x in [0.3, 0.9, 1.7]) {
          const h = 1e-6;
          final numeric = (f(x + h) - f(x - h)) / (2 * h);
          expect(df(x), closeTo(numeric, 1e-6), reason: '$source at $x');
        }
      }
    });

    test('antiderivatives of linear arguments, by parts and squares', () {
      String integral(String s) => Expr.parse(s).antiderivative('x').toString();
      expect(integral('sinh(x)'), 'cosh(x)');
      expect(integral('cosh(x)'), 'sinh(x)');
      expect(integral('sinh(3*x + 1)'), 'cosh(3*x + 1)/3');
      expect(integral('x*sinh(x)'), 'x*cosh(x) - sinh(x)');
      expect(integral('asinh(x)'), 'x*asinh(x) - sqrt(x^2 + 1)');
      // antiderivative() verifies every result by differentiating it; this
      // checks the remaining rules give the right definite integrals too.
      expect(
        Expr.parse('cosh(x)').definiteIntegral('x', 0, 1),
        closeTo(sinh(1), 1e-12),
      );
      expect(
        Expr.parse('cosh(x)^2').definiteIntegral('x', 0, 1),
        closeTo((sinh(2) / 2 + 1) / 2, 1e-12),
      );
      expect(
        Expr.parse('sinh(x)^2').definiteIntegral('x', 0, 1),
        closeTo((sinh(2) / 2 - 1) / 2, 1e-12),
      );
      expect(
        Expr.parse('x^2*cosh(2x)').definiteIntegral('x', 0, 1),
        closeTo(_simpson((x) => x * x * cosh(2 * x), 0, 1), 1e-9),
      );
      expect(
        Expr.parse('acosh(x)').definiteIntegral('x', 1, 3),
        closeTo(
          _simpson((x) => math.log(x + math.sqrt(x * x - 1)), 1, 3),
          1e-4,
        ),
      );
      expect(
        Expr.parse('atanh(x)').definiteIntegral('x', 0, 0.5),
        closeTo(
          _simpson((x) => 0.5 * math.log((1 + x) / (1 - x)), 0, 0.5),
          1e-9,
        ),
      );
    });
  });
}

double _simpson(double Function(double) f, double a, double b) {
  const n = 2000;
  final h = (b - a) / n;
  var sum = f(a) + f(b);
  for (var i = 1; i < n; i++) {
    sum += f(a + i * h) * (i.isOdd ? 4 : 2);
  }
  return sum * h / 3;
}
