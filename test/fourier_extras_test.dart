import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';
import 'package:test/test.dart';

void main() {
  group('halfRangeSineSeries', () {
    test('f(x) = 1 on [0, π] gives 4/(nπ) for odd n and 0 for even n', () {
      final s = halfRangeSineSeries((_) => 1, math.pi, 9);
      expect(s.period, closeTo(2 * math.pi, 1e-12));
      expect(s.a0, 0);
      for (var n = 1; n <= 9; n++) {
        final expected = n.isOdd ? 4 / (n * math.pi) : 0.0;
        expect(s.b[n - 1], closeTo(expected, 1e-10), reason: 'n = $n');
        expect(s.a[n - 1], 0);
      }
      expect(s(math.pi / 2), closeTo(1, 0.1));
      expect(s(0), 0);
    });
  });

  group('halfRangeCosineSeries', () {
    test('f(x) = x on [0, L] gives a0 = L and −4L/(nπ)² for odd n', () {
      const length = 3.0;
      final s = halfRangeCosineSeries((x) => x, length, 8);
      expect(s.period, 2 * length);
      expect(s.a0, closeTo(length, 1e-10));
      for (var n = 1; n <= 8; n++) {
        final expected = n.isOdd
            ? -4 * length / (n * n * math.pi * math.pi)
            : 0.0;
        expect(s.a[n - 1], closeTo(expected, 1e-10), reason: 'n = $n');
        expect(s.b[n - 1], 0);
      }
      // The even mirror is continuous, so the series converges everywhere.
      final fine = halfRangeCosineSeries((x) => x, length, 200);
      expect(fine(0), closeTo(0, 0.01));
      expect(fine(length), closeTo(length, 0.01));
      expect(fine(-1), closeTo(1, 0.01));
    });

    test('rejects a non-positive length', () {
      expect(() => halfRangeCosineSeries((x) => x, 0, 3), throwsArgumentError);
      expect(() => halfRangeSineSeries((x) => x, -1, 3), throwsArgumentError);
    });
  });

  group('harmonicAnalysis', () {
    double poly(double t) =>
        7 +
        2 * math.cos(t) -
        3 * math.sin(t) +
        0.5 * math.cos(2 * t) +
        4 * math.sin(3 * t) +
        1.5 * math.cos(6 * t);
    const n = 12;
    final samples = [for (var k = 0; k < n; k++) poly(2 * math.pi * k / n)];

    test('recovers a trigonometric polynomial exactly from 12 samples', () {
      final s = harmonicAnalysis(samples, 6, period: 2 * math.pi);
      expect(s.a0 / 2, closeTo(7, 1e-12));
      const a = [2.0, 0.5, 0, 0, 0, 1.5];
      const b = [-3.0, 0, 4, 0, 0, 0];
      for (var m = 0; m < 6; m++) {
        expect(s.a[m], closeTo(a[m], 1e-12), reason: 'a${m + 1}');
        expect(s.b[m], closeTo(b[m], 1e-12), reason: 'b${m + 1}');
      }
      for (final t in [0.3, 1.7, 4.2]) {
        expect(s(t), closeTo(poly(t), 1e-12));
      }
    });

    test('matches the DFT: aₖ = 2Re(Xₖ)/N, bₖ = −2Im(Xₖ)/N', () {
      final s = harmonicAnalysis(samples, 5);
      expect(s.period, n);
      final x = dft(samples);
      expect(s.a0, closeTo(2 * x[0].real / n, 1e-12));
      for (var k = 1; k <= 5; k++) {
        expect(s.a[k - 1], closeTo(2 * x[k].real / n, 1e-12));
        expect(s.b[k - 1], closeTo(-2 * x[k].imaginary / n, 1e-12));
      }
    });

    test('rejects harmonics above the Nyquist limit', () {
      expect(() => harmonicAnalysis(samples, 7), throwsArgumentError);
      expect(() => harmonicAnalysis([], 0), throwsArgumentError);
    });
  });
}
