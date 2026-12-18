import 'package:dart_eng_math/dart_eng_math.dart';
import 'package:test/test.dart';

void main() {
  group('toBase / fromBase', () {
    test('match Dart radix conversion across bases and signs', () {
      for (final base in [2, 3, 8, 10, 16, 36]) {
        for (final v in [0, 1, 7, 255, 1000, 123456789, -1, -42, -99999]) {
          final text = toBase(v, base);
          expect(text, v.toRadixString(base), reason: '$v in base $base');
          expect(fromBase(text, base), v);
        }
      }
    });

    test('handles the most negative int', () {
      const min = -9223372036854775808;
      expect(fromBase(toBase(min, 2), 2), min);
      expect(toBase(min, 16), '-8000000000000000');
    });

    test('fromBase is case-insensitive and validates digits', () {
      expect(fromBase('FF', 16), 255);
      expect(fromBase('+z', 36), 35);
      expect(() => fromBase('12', 2), throwsFormatException);
      expect(() => fromBase('-', 10), throwsFormatException);
      expect(() => toBase(5, 1), throwsArgumentError);
      expect(() => fromBase('1', 37), throwsArgumentError);
    });
  });

  group('fractionToBase', () {
    test('terminating fractions are exact', () {
      expect(fractionToBase(0.625, 2), '0.101');
      expect(fractionToBase(10.75, 16), 'a.c');
      expect(fractionToBase(-2.5, 2), '-10.1');
      expect(fractionToBase(3.0, 2), '11');
    });

    test('0.1 repeats in binary and is cut off', () {
      expect(fractionToBase(0.1, 2, 12), '0.000110011001…');
      expect(fractionToBase(1 / 3, 3, 5), startsWith('0.1'));
    });
  });

  group('dividePolynomial', () {
    test('quotient × divisor + remainder rebuilds the dividend', () {
      final p = Polynomial([2, -3, 0, 5, -1]);
      final d = Polynomial([1, 1, -2]);
      final (:quotient, :remainder) = dividePolynomial(p, d);
      expect(remainder.degree, lessThan(d.degree));
      for (final x in [-2.0, 0.5, 3.0]) {
        expect(quotient(x) * d(x) + remainder(x), closeTo(p(x), 1e-9));
      }
    });

    test('remainder theorem: dividing by x − a leaves p(a)', () {
      final p = Polynomial([1, -6, 11, -6]); // (x−1)(x−2)(x−3)
      expect(dividePolynomial(p, Polynomial([1, -4])).remainder(0), p(4));
      final exact = dividePolynomial(p, Polynomial([1, -2]));
      expect(exact.remainder.isZero, isTrue);
      expect(exact.quotient, Polynomial([1, -4, 3]));
    });

    test('smaller dividend is all remainder', () {
      final r = dividePolynomial(Polynomial([3, 1]), Polynomial([1, 0, 1]));
      expect(r.quotient.isZero, isTrue);
      expect(r.remainder, Polynomial([3, 1]));
    });
  });

  group('signChart', () {
    test('quadratic x² − x − 6 is positive outside its roots', () {
      final chart = signChart(Polynomial([1, -1, -6]));
      expect(chart.map((i) => i.sign), [1, -1, 1]);
      expect(chart[1].from, closeTo(-2, 1e-9));
      expect(chart[1].to, closeTo(3, 1e-9));
      expect(chart.first.from, double.negativeInfinity);
      expect(chart.last.to, double.infinity);
    });

    test('quotient (x − 1)/(x + 2) uses roots of both parts', () {
      final chart = signChart(Polynomial([1, -1]), Polynomial([1, 2]));
      expect(chart.map((i) => i.sign), [1, -1, 1]);
      expect(chart[1].from, closeTo(-2, 1e-9));
      expect(chart[1].to, closeTo(1, 1e-9));
    });

    test('no real roots gives one interval; a double root keeps its sign', () {
      expect(signChart(Polynomial([1, 0, 1])).single.sign, 1);
      expect(signChart(Polynomial([1, -2, 1])).map((i) => i.sign), [1, 1]);
    });
  });

  group('cramer', () {
    test('agrees with Matrix.solve', () {
      final a = [
        [2, 1, 1],
        [1, 2, 0],
        [0, 1, 3],
      ];
      final b = [12, 7, 14];
      final x = cramer(a, b);
      final expected = Matrix.fromRows(a).solve(b);
      for (var i = 0; i < 3; i++) {
        expect(x[i], closeTo(expected[i], 1e-12));
      }
    });

    test('2×2 by hand: x = det(A₁)/det(A)', () {
      expect(
        cramer(
          [
            [2, 1],
            [1, 3],
          ],
          [8, 9],
        ),
        [closeTo(3, 1e-12), closeTo(2, 1e-12)],
      );
    });

    test('throws on singular or mis-shaped input', () {
      expect(
        () => cramer(
          [
            [1, 2],
            [2, 4],
          ],
          [1, 1],
        ),
        throwsStateError,
      );
      expect(
        () => cramer(
          [
            [1, 2, 3],
          ],
          [1],
        ),
        throwsArgumentError,
      );
      expect(
        () => cramer(
          [
            [1, 0],
            [0, 1],
          ],
          [1],
        ),
        throwsArgumentError,
      );
    });

    test('tiny but well-scaled systems are not called singular', () {
      final x = cramer(
        [
          [1e-8, 0],
          [0, 1e-8],
        ],
        [1e-8, 2e-8],
      );
      expect(x[0], closeTo(1, 1e-12));
      expect(x[1], closeTo(2, 1e-12));
    });
  });
}
