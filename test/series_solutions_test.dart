import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';
import 'package:test/test.dart';

void main() {
  group('seriesSolutionCoefficients', () {
    test('y\'\' = −y with a₀ = 1, a₁ = 0 gives the cosine series', () {
      final a = seriesSolutionCoefficients(
        (n, a) => -a[n - 2] / (n * (n - 1)),
        1,
        0,
        8,
      );
      expect(a, hasLength(8));
      expect(a[2], -0.5);
      expect(a[4], closeTo(1 / 24, 1e-15));
      expect(a[6], closeTo(-1 / 720, 1e-15));
      expect(a[3], 0);
    });

    test('returns exactly count coefficients, even fewer than two', () {
      expect(seriesSolutionCoefficients((n, a) => 0, 3, 4, 1), [3]);
      expect(seriesSolutionCoefficients((n, a) => 0, 3, 4, 0), isEmpty);
    });
  });

  group('gammaFunction', () {
    test('matches factorials and √π', () {
      expect(gammaFunction(5), 24);
      expect(gammaFunction(1), 1);
      expect(gammaFunction(0.5), closeTo(math.sqrt(math.pi), 1e-14));
      expect(gammaFunction(1.5), closeTo(math.sqrt(math.pi) / 2, 1e-14));
      expect(gammaFunction(-0.5), closeTo(-2 * math.sqrt(math.pi), 1e-13));
    });

    test('throws at the poles', () {
      expect(() => gammaFunction(0), throwsArgumentError);
      expect(() => gammaFunction(-3), throwsArgumentError);
    });
  });

  group('besselJ', () {
    test('values at 0', () {
      expect(besselJ(0, 0), 1);
      expect(besselJ(1, 0), 0);
    });

    test('known values from the series and the large-x branch', () {
      expect(besselJ(0, 1), closeTo(0.7651976865579666, 1e-15));
      expect(besselJ(1, 1), closeTo(0.4400505857449335, 1e-15));
      expect(besselJ(0, 30), closeTo(-0.0863679835810403, 1e-13));
      // Series and backward recurrence agree where they meet.
      for (final n in [0, 1, 4]) {
        expect(besselJ(n, 12.0000001), closeTo(besselJ(n, 11.9999999), 1e-7));
      }
    });

    test('symmetry for negative order and argument', () {
      expect(besselJ(-1, 2), closeTo(-besselJ(1, 2), 1e-15));
      expect(besselJ(1, -2), closeTo(-besselJ(1, 2), 1e-15));
      expect(besselJ(2, -2), closeTo(besselJ(2, 2), 1e-15));
    });

    test('besselJReal agrees with whole orders and J½', () {
      expect(besselJReal(0, 3), closeTo(besselJ(0, 3), 1e-13));
      expect(besselJReal(2, 5), closeTo(besselJ(2, 5), 1e-13));
      expect(
        besselJReal(0.5, 1),
        closeTo(math.sqrt(2 / math.pi) * math.sin(1), 1e-14),
      );
    });

    test('zeros of J₀ and J₁', () {
      final z0 = besselJZeros(0, 3);
      expect(z0[0], closeTo(2.404825557695773, 1e-13));
      expect(z0[1], closeTo(5.520078110286311, 1e-13));
      expect(z0[2], closeTo(8.653727912911013, 1e-12));
      expect(besselJZeros(1, 1).single, closeTo(3.831705970207512, 1e-13));
    });
  });

  group('Legendre', () {
    test('P₂(x) = (3x² − 1)/2', () {
      for (final x in [-1.0, -0.3, 0.0, 0.4, 1.0]) {
        expect(legendreP(2, x), closeTo((3 * x * x - 1) / 2, 1e-15));
      }
      expect(legendreCoefficients(2), [-0.5, 0, 1.5]);
    });

    test('coefficients match P₅ = (63x⁵ − 70x³ + 15x)/8', () {
      expect(legendreCoefficients(5), [0, 15 / 8, 0, -70 / 8, 0, 63 / 8]);
      expect(legendreP(5, 1), closeTo(1, 1e-15));
    });

    test('roots of P₅ are the 5-point Gauss–Legendre nodes', () {
      const nodes = [
        -0.9061798459386640,
        -0.5384693101056831,
        0.0,
        0.5384693101056831,
        0.9061798459386640,
      ];
      final roots = legendreRoots(5);
      for (var i = 0; i < 5; i++) {
        expect(roots[i], closeTo(nodes[i], 1e-15));
      }
      // gaussLegendre samples at those nodes, so it is exact for x⁸.
      expect(
        gaussLegendre((x) => math.pow(x, 8).toDouble(), -1, 1),
        closeTo(2 / 9, 1e-15),
      );
    });
  });
}
