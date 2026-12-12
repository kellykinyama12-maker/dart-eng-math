import 'package:dart_eng_math/dart_eng_math.dart';
import 'package:test/test.dart';

void main() {
  group('regressions', () {
    test('quadratic keeps a tiny root next to a huge one', () {
      // x² + 1e8·x + 1 = 0: roots ≈ -1e-8 and -1e8. The textbook formula
      // loses most digits of the small root to cancellation.
      final (small, large) = quadratic(0, 1, 1e8, 1);
      expect(small.real, closeTo(-1.0000000000000000e-8, 1e-22));
      expect(large.real, closeTo(-1e8, 1e-6));
    });

    test('quadratic root order and zero roots', () {
      final (p, m) = quadratic(0, 1, -3, 2);
      expect((p.real, m.real), (2.0, 1.0));
      final (z1, z2) = quadratic(0, 1, 0, 0);
      expect((z1.real, z2.real), (0.0, 0.0));
      final (n1, n2) = quadratic(0, -1, 0, 4); // -x² + 4 = 0
      expect({n1.real, n2.real}, {-2.0, 2.0});
    });

    test('first-principles derivative no longer returns NaN', () {
      expect(derivative((x) => x * x, x: 3), closeTo(6, 1e-8));
      expect(derivative((x) => x * x, x: 1e6), closeTo(2e6, 1e-2));
    });
  });

  group('polynomial repeated roots', () {
    List<double> realParts(List<Complex> roots) {
      expect(roots.every((r) => r.isReal), isTrue, reason: '$roots');
      return [for (final r in roots) r.real.toDouble()]..sort();
    }

    test('double root is exact and real', () {
      // (2x − 1)(x − 2)² — previously 2 ± 1.9e-8i.
      final roots = realParts(polynomial(4, [2, -9, 12, 0]));
      expect(roots[0], closeTo(0.5, 1e-14));
      expect(roots[1], closeTo(2, 1e-14));
      expect(roots[2], closeTo(2, 1e-14));
    });

    test('triple and quadruple roots', () {
      expect(
        realParts(polynomial(0, [1, -3, 3, -1])), // (x − 1)³
        everyElement(closeTo(1, 1e-12)),
      );
      expect(
        realParts(polynomial(0, [1, -12, 54, -108, 81])), // (x − 3)⁴
        everyElement(closeTo(3, 1e-10)),
      );
    });

    test('close but distinct roots are not merged', () {
      // (x − 1)(x − 1.001)(x + 3)
      final roots = realParts(polynomial(0, [1, 0.999, -5.002, 3.003]));
      expect(roots[0], closeTo(-3, 1e-12));
      expect(roots[1], closeTo(1, 1e-12));
      expect(roots[2], closeTo(1.001, 1e-12));
    });

    test('repeated complex pair', () {
      // (x² + 1)² = x⁴ + 2x² + 1: roots ±i, each twice.
      final roots = polynomial(0, [1, 0, 2, 0, 1]);
      for (final r in roots) {
        expect(r.real.abs(), lessThan(1e-12));
        expect(r.imaginary.abs(), closeTo(1, 1e-12));
      }
    });
  });

  group('binomial', () {
    test('expansion coefficients of (2x - 3)^4', () {
      expect(binomialExpansionCoefficients(2, -3, 4), [16, -96, 216, -216, 81]);
      expect(coefficientOf(2, -3, 4, 1), -216);
    });

    test('solving via expansion finds the real root of (x - 1)^3 = 8', () {
      final roots = solveBinomialByExpansion(8, 1, -1, 3);
      expect(roots.where((r) => r.isReal).single.real, closeTo(3, 1e-9));
    });

    test('binomial series approximates (1 + x)^r', () {
      expect(binomialSeries(0.1, -2, terms: 30), closeTo(1 / 1.21, 1e-12));
    });

    test('distribution and k-out-of-n reliability', () {
      expect(binomialProbability(10, 3, 0.5), closeTo(120 / 1024, 1e-12));
      expect(kOutOfNReliability(2, 3, 0.9), closeTo(0.972, 1e-12));
    });

    test('probability stays finite for large n', () {
      // nCr(1000, 50) overflows int; the distribution must still sum to 1.
      expect(binomialCdf(1000, 1000, 0.05), closeTo(1, 1e-9));
      expect(binomialProbability(1000, 50, 0.05), closeTo(0.05779, 1e-5));
    });

    test('nCr is exact up to the int limit, then refuses to overflow', () {
      // 62C31 needs gcd reduction: the naive product overflows first.
      expect(nCr(62, 31), 465428353255261088);
      expect(BigInt.from(nCr(66, 33)), nCrBig(66, 33));
      expect(() => nCr(68, 34), throwsArgumentError);
      expect(nCrBig(100, 50).toString(), '100891344545564193334812497256');
    });
  });
}
